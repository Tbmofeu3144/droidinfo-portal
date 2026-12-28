import hmac
import os
import re
import secrets
import sqlite3
from datetime import datetime, timezone
from functools import wraps
from pathlib import Path

import requests
from flask import (
    Flask, abort, flash, jsonify, redirect, render_template, request,
    send_from_directory, session, url_for
)
from werkzeug.security import check_password_hash
from werkzeug.middleware.proxy_fix import ProxyFix
from authlib.integrations.flask_client import OAuth
from werkzeug.utils import secure_filename

BASE = Path(__file__).resolve().parent
DB_PATH = Path(os.environ.get("DATABASE_PATH", str(BASE / "droidinfo.db")))
UPLOAD_DIR = Path(os.environ.get("UPLOAD_DIR", str(BASE / "static" / "uploads")))
UPLOAD_DIR.mkdir(parents=True, exist_ok=True)
DB_PATH.parent.mkdir(parents=True, exist_ok=True)

app = Flask(__name__)
app.secret_key = os.environ.get("SECRET_KEY") or secrets.token_hex(32)
app.wsgi_app = ProxyFix(app.wsgi_app, x_proto=1, x_host=1)
app.config.update(
    SESSION_COOKIE_HTTPONLY=True,
    SESSION_COOKIE_SAMESITE="Lax",
    SESSION_COOKIE_SECURE=bool(os.environ.get("RENDER")),
)
oauth = OAuth(app)
GOOGLE_CLIENT_ID = os.environ.get("GOOGLE_CLIENT_ID", "").strip()
GOOGLE_CLIENT_SECRET = os.environ.get("GOOGLE_CLIENT_SECRET", "").strip()
if GOOGLE_CLIENT_ID and GOOGLE_CLIENT_SECRET:
    oauth.register(
        name="google",
        client_id=GOOGLE_CLIENT_ID,
        client_secret=GOOGLE_CLIENT_SECRET,
        server_metadata_url="https://accounts.google.com/.well-known/openid-configuration",
        client_kwargs={"scope": "openid email profile"},
    )
app.config["MAX_CONTENT_LENGTH"] = int(os.environ.get("MAX_UPLOAD_MB", "1024")) * 1024 * 1024

ADMIN_PASSWORD = os.environ.get("ADMIN_PASSWORD")
ADMIN_PASSWORD_HASH = os.environ.get("ADMIN_PASSWORD_HASH")
ADMIN_GOOGLE_EMAIL = os.environ.get("ADMIN_GOOGLE_EMAIL", "").strip().lower()
# A non-linked admin URL; authentication below remains the actual access control.
ADMIN_PATH = os.environ.get("ADMIN_PATH", "/secret-admin").rstrip("/") or "/secret-admin"
if not ADMIN_PATH.startswith("/"):
    raise RuntimeError("ADMIN_PATH must start with /.")
TELEGRAM_BOT_TOKEN = os.environ.get("TELEGRAM_BOT_TOKEN", "").strip()
TELEGRAM_WEBHOOK_SECRET = os.environ.get("TELEGRAM_WEBHOOK_SECRET", "").strip()
ADMIN_TELEGRAM_ID = os.environ.get("ADMIN_TELEGRAM_ID", "8708664534").strip()
SUPPORT_BOT_USERNAME = "DroidInfoSupportBot"

CATEGORIES = {
    "bug": "🐛 Сообщить об ошибке",
    "question": "❓ Задать вопрос",
    "idea": "💡 Предложить улучшение",
    "install": "📦 Проблема с установкой",
}


def db():
    conn = sqlite3.connect(DB_PATH, timeout=20)
    conn.row_factory = sqlite3.Row
    return conn


def init_db():
    with db() as con:
        con.execute("""CREATE TABLE IF NOT EXISTS releases (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            version TEXT NOT NULL,
            notes TEXT NOT NULL,
            published_at TEXT NOT NULL,
            exe_file TEXT,
            zip_file TEXT
        )""")
        columns = {row["name"] for row in con.execute("PRAGMA table_info(releases)")}
        for column in ("apk_file", "ipa_file"):
            if column not in columns:
                con.execute(f"ALTER TABLE releases ADD COLUMN {column} TEXT")
        if "github_release_url" not in columns:
            con.execute("ALTER TABLE releases ADD COLUMN github_release_url TEXT")
        con.execute("""CREATE TABLE IF NOT EXISTS support_tickets (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER NOT NULL,
            username TEXT,
            category TEXT NOT NULL,
            message TEXT NOT NULL,
            created_at TEXT NOT NULL,
            status TEXT NOT NULL DEFAULT 'open'
        )""")
        con.execute("""CREATE TABLE IF NOT EXISTS support_pending (
            user_id INTEGER PRIMARY KEY,
            category TEXT NOT NULL
        )""")


def telegram_call(method, payload):
    if not TELEGRAM_BOT_TOKEN:
        return None
    try:
        response = requests.post(
            f"https://api.telegram.org/bot{TELEGRAM_BOT_TOKEN}/{method}",
            json=payload,
            timeout=12,
        )
        response.raise_for_status()
        result = response.json()
        if not result.get("ok"):
            app.logger.warning("Telegram API returned an unsuccessful response.")
            return None
        return result.get("result")
    except requests.RequestException:
        app.logger.exception("Telegram API request failed.")
        return None


def telegram_send(chat_id, text, reply_markup=None):
    payload = {"chat_id": chat_id, "text": text}
    if reply_markup:
        payload["reply_markup"] = reply_markup
    return telegram_call("sendMessage", payload)


def handle_telegram_update(update):
    message = update.get("message") or update.get("edited_message")
    callback = update.get("callback_query")

    if callback:
        callback_id = callback.get("id")
        callback_data = callback.get("data", "")
        user = callback.get("from", {})
        user_id = user.get("id")
        telegram_call("answerCallbackQuery", {"callback_query_id": callback_id})
        if not user_id or not callback_data.startswith("cat:"):
            return
        category = callback_data.split(":", 1)[1]
        if category not in CATEGORIES:
            return
        with db() as con:
            con.execute(
                "INSERT INTO support_pending(user_id, category) VALUES(?, ?) "
                "ON CONFLICT(user_id) DO UPDATE SET category=excluded.category",
                (user_id, category),
            )
        telegram_send(
            user_id,
            f"Тема: {CATEGORIES[category]}\n\n"
            "Напиши одним сообщением, что произошло или чем мы можем помочь. "
            "По возможности укажи версию DroidInfo и Windows.",
        )
        return

    if not message:
        return
    chat = message.get("chat", {})
    user = message.get("from", {})
    user_id = user.get("id")
    chat_id = chat.get("id")
    text = (message.get("text") or "").strip()
    if not user_id or not chat_id or not text:
        return

    # Admin commands
    if str(user_id) == ADMIN_TELEGRAM_ID:
        if text.startswith("/reply"):
            parts = text.split(maxsplit=2)
            if len(parts) < 3 or not parts[1].isdigit():
                telegram_send(chat_id, "Формат: /reply НОМЕР текст ответа")
                return
            ticket_id = int(parts[1])
            with db() as con:
                ticket = con.execute(
                    "SELECT user_id FROM support_tickets WHERE id=?",
                    (ticket_id,),
                ).fetchone()
            if not ticket:
                telegram_send(chat_id, "Обращение не найдено.")
                return
            result = telegram_send(
                ticket["user_id"],
                f"💬 Ответ поддержки DroidInfo по обращению №{ticket_id}:\n\n{parts[2]}",
            )
            telegram_send(
                chat_id,
                f"✅ Ответ отправлен по обращению №{ticket_id}."
                if result else "Не удалось отправить ответ пользователю.",
            )
            return

        if text.startswith("/close"):
            parts = text.split(maxsplit=1)
            if len(parts) < 2 or not parts[1].isdigit():
                telegram_send(chat_id, "Формат: /close НОМЕР")
                return
            with db() as con:
                cur = con.execute(
                    "UPDATE support_tickets SET status='closed' WHERE id=?",
                    (int(parts[1]),),
                )
            telegram_send(chat_id, "Обращение закрыто." if cur.rowcount else "Обращение не найдено.")
            return

        if text.startswith("/tickets"):
            with db() as con:
                rows = con.execute(
                    "SELECT id, category, username, created_at FROM support_tickets "
                    "WHERE status='open' ORDER BY id DESC LIMIT 20"
                ).fetchall()
            if not rows:
                telegram_send(chat_id, "Открытых обращений пока нет.")
                return
            lines = ["📋 Открытые обращения:"]
            for row in rows:
                username = f"@{row['username']}" if row["username"] else "без username"
                lines.append(
                    f"№{row['id']} · {CATEGORIES.get(row['category'], row['category'])} · {username}"
                )
            telegram_send(chat_id, "\n".join(lines))
            return

    if text.startswith("/start"):
        keyboard = [
            [{"text": label, "callback_data": f"cat:{key}"}]
            for key, label in CATEGORIES.items()
        ]
        telegram_send(
            chat_id,
            "Привет! Это техническая поддержка DroidInfo.\n\nВыбери тему обращения:",
            {"inline_keyboard": keyboard},
        )
        return

    with db() as con:
        pending = con.execute(
            "SELECT category FROM support_pending WHERE user_id=?",
            (user_id,),
        ).fetchone()
    if not pending:
        telegram_send(chat_id, "Чтобы создать обращение, отправь /start и выбери тему.")
        return

    category = pending["category"]
    username = user.get("username")
    created = datetime.now(timezone.utc).isoformat(timespec="seconds")
    with db() as con:
        cur = con.execute(
            """INSERT INTO support_tickets
               (user_id, username, category, message, created_at)
               VALUES (?, ?, ?, ?, ?)""",
            (user_id, username, category, text[:8000], created),
        )
        ticket_id = cur.lastrowid
        con.execute("DELETE FROM support_pending WHERE user_id=?", (user_id,))

    telegram_send(
        chat_id,
        f"✅ Обращение №{ticket_id} отправлено в поддержку DroidInfo.\n"
        "Мы ответим тебе здесь, в Telegram.",
    )
    username_label = f"@{username}" if username else "не указан"
    admin_text = (
        f"📩 Новое обращение DroidInfo №{ticket_id}\n"
        f"Тема: {CATEGORIES.get(category, category)}\n"
        f"Пользователь: {user.get('first_name', '')} {user.get('last_name', '')}\n"
        f"Username: {username_label}\n"
        f"Telegram ID: {user_id}\n\n{text[:3500]}\n\n"
        f"Ответ: /reply {ticket_id} текст ответа\n"
        f"Закрыть: /close {ticket_id}"
    )
    telegram_send(ADMIN_TELEGRAM_ID, admin_text)


def login_required(fn):
    @wraps(fn)
    def wrapper(*args, **kwargs):
        if not session.get("user"):
            return redirect(url_for("google_login", next=request.full_path.rstrip("?")))
        return fn(*args, **kwargs)
    return wrapper


def safe_next(value):
    # Only allow same-site relative paths to avoid open redirects.
    return value if value and value.startswith("/") and not value.startswith("//") else url_for("index")


def admin_required(fn):
    @wraps(fn)
    def wrapper(*args, **kwargs):
        if not session.get("user") or not session.get("admin"):
            return redirect(url_for("login", next=request.path))
        if ADMIN_GOOGLE_EMAIL and session.get("user", {}).get("email") != ADMIN_GOOGLE_EMAIL:
            abort(403)
        return fn(*args, **kwargs)
    return wrapper


def valid_version(value):
    return bool(re.fullmatch(r"\d+(?:\.\d+){1,3}(?:[-+][A-Za-z0-9.-]+)?", value.strip()))


def save_upload(field, version, ext):
    file = request.files.get(field)
    if not file or not file.filename:
        return None
    original = secure_filename(file.filename)
    if not original.lower().endswith("." + ext):
        raise ValueError(f"Для поля {field.upper()} нужен файл .{ext}")
    safe_version = re.sub(r"[^A-Za-z0-9._-]", "_", version)
    name = f"DroidInfo-PC-{safe_version}.{ext}"
    file.save(UPLOAD_DIR / name)
    return name


def mirror_release_to_github(version, notes, files):
    """Create/update the matching GitHub Release and mirror uploaded assets."""
    token = os.environ.get("GITHUB_RELEASES_TOKEN", "").strip()
    repo = os.environ.get("GITHUB_RELEASES_REPO", "Tbmofeu3144/DroidInfo-releases-").strip()
    if not token:
        return None, "В Render не задан GITHUB_RELEASES_TOKEN."
    if not re.fullmatch(r"[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+", repo):
        return None, "Неверно задан GITHUB_RELEASES_REPO."

    api = "https://api.github.com"
    headers = {
        "Accept": "application/vnd.github+json",
        "Authorization": "Bearer " + token,
        "X-GitHub-Api-Version": "2022-11-28",
    }
    tag = "v" + version
    release_url = api + "/repos/" + repo + "/releases/tags/" + tag
    try:
        response = requests.get(release_url, headers=headers, timeout=20)
        if response.status_code == 404:
            prerelease = bool(re.search(r"(?:alpha|beta|rc)", version, re.IGNORECASE))
            response = requests.post(
                api + "/repos/" + repo + "/releases",
                headers=headers,
                json={
                    "tag_name": tag,
                    "name": "DroidInfo " + version,
                    "body": notes,
                    "draft": False,
                    "prerelease": prerelease,
                },
                timeout=30,
            )
        response.raise_for_status()
        release = response.json()
        upload_url = release.get("upload_url", "").split("{", 1)[0]
        if not upload_url:
            raise RuntimeError("GitHub не вернул адрес загрузки файлов.")

        for filename in files:
            asset_name = Path(filename).name
            assets_response = requests.get(
                api + "/repos/" + repo + "/releases/" + str(release["id"]) + "/assets",
                headers=headers,
                timeout=20,
            )
            assets_response.raise_for_status()
            for asset in assets_response.json():
                if asset.get("name") == asset_name:
                    delete_response = requests.delete(
                        api + "/repos/" + repo + "/releases/assets/" + str(asset["id"]),
                        headers=headers,
                        timeout=20,
                    )
                    delete_response.raise_for_status()

            with (UPLOAD_DIR / filename).open("rb") as file_handle:
                upload_response = requests.post(
                    upload_url + "?name=" + requests.utils.quote(asset_name),
                    headers={
                        **headers,
                        "Content-Type": "application/octet-stream",
                    },
                    data=file_handle,
                    timeout=(30, 900),
                )
            upload_response.raise_for_status()

        return release.get("html_url"), None
    except (requests.RequestException, KeyError, RuntimeError, ValueError) as exc:
        app.logger.warning("GitHub release mirroring failed: %s", str(exc)[:500])
        return None, "GitHub не получил копию файлов: " + str(exc)[:300]


@app.after_request
def security_headers(response):
    response.headers["X-Content-Type-Options"] = "nosniff"
    response.headers["X-Frame-Options"] = "DENY"
    response.headers["Referrer-Policy"] = "strict-origin-when-cross-origin"
    response.headers["X-Content-Type-Options"] = "nosniff"
    return response


@app.route("/healthz")
def healthz():
    return jsonify(status="ok")


@app.route("/login")
def google_login():
    if session.get("user"):
        return redirect(safe_next(request.args.get("next")))
    if not (GOOGLE_CLIENT_ID and GOOGLE_CLIENT_SECRET):
        return render_template("auth.html", oauth_ready=False), 503
    return render_template("auth.html", oauth_ready=True)


@app.route("/auth/google")
def google_authorize():
    session["oauth_next"] = request.args.get("next")
    if not (GOOGLE_CLIENT_ID and GOOGLE_CLIENT_SECRET):
        flash("Вход через Google ещё не настроен. Администратору нужно добавить OAuth-ключи в Render.", "error")
        return redirect(url_for("google_login"))
    redirect_uri = url_for("google_callback", _external=True)
    return oauth.google.authorize_redirect(redirect_uri)


@app.route("/auth/google/callback")
def google_callback():
    if not (GOOGLE_CLIENT_ID and GOOGLE_CLIENT_SECRET):
        return redirect(url_for("google_login"))
    try:
        token = oauth.google.authorize_access_token()
        userinfo = token.get("userinfo") or oauth.google.userinfo()
    except Exception:
        app.logger.exception("Google OAuth callback failed")
        flash("Не удалось войти через Google. Попробуй ещё раз.", "error")
        return redirect(url_for("google_login"))
    email = (userinfo.get("email") or "").strip().lower()
    if not email or not userinfo.get("email_verified"):
        flash("Google не подтвердил адрес аккаунта. Попробуй другой аккаунт.", "error")
        return redirect(url_for("google_login"))
    destination = session.pop("oauth_next", None) or request.args.get("next")
    session.clear()
    session["user"] = {
        "email": email,
        "name": userinfo.get("name") or email,
        "picture": userinfo.get("picture"),
    }
    return redirect(safe_next(destination))


@app.route("/logout", methods=["POST"])
def google_logout():
    session.clear()
    return redirect(url_for("google_login"))


@app.route("/")
@login_required
def index():
    with db() as con:
        releases = con.execute("SELECT * FROM releases ORDER BY id DESC").fetchall()
    latest = releases[0] if releases else None
    return render_template(
        "index.html",
        latest=latest,
        releases=releases,
        support_url=f"https://t.me/{SUPPORT_BOT_USERNAME}",
    )


@app.route("/telegram/webhook", methods=["POST"])
def telegram_webhook():
    expected = TELEGRAM_WEBHOOK_SECRET
    supplied = request.headers.get("X-Telegram-Bot-Api-Secret-Token", "")
    if not expected or not hmac.compare_digest(supplied, expected):
        abort(403)
    update = request.get_json(silent=True) or {}
    handle_telegram_update(update)
    return jsonify(ok=True)


@app.route("/download/<int:release_id>/<kind>")
@login_required
def download(release_id, kind):
    if kind not in ("exe", "zip", "apk", "ipa"):
        abort(404)
    with db() as con:
        row = con.execute("SELECT * FROM releases WHERE id=?", (release_id,)).fetchone()
    if not row:
        abort(404)

    filename = row[f"{kind}_file"]
    if not filename:
        abort(404)

    # GitHub Releases is the durable primary file store. Keep the local copy
    # as a fallback for releases that have not been mirrored successfully.
    if row["github_release_url"]:
        repo = os.environ.get(
            "GITHUB_RELEASES_REPO", "Tbmofeu3144/DroidInfo-releases-"
        ).strip()
        tag = "v" + row["version"]
        asset_url = (
            "https://github.com/" + repo + "/releases/download/"
            + requests.utils.quote(tag, safe="")
            + "/" + requests.utils.quote(filename, safe="")
        )
        return redirect(asset_url, code=302)

    local_file = UPLOAD_DIR / filename
    if local_file.is_file():
        return send_from_directory(
            UPLOAD_DIR, filename, as_attachment=True, download_name=filename
        )
    abort(404)


@app.route(f"{ADMIN_PATH}/login", methods=["GET", "POST"])
@login_required
def login():
    if request.method == "POST":
        password = request.form.get("password", "")
        valid = False
        if ADMIN_PASSWORD_HASH:
            valid = check_password_hash(ADMIN_PASSWORD_HASH, password)
        elif ADMIN_PASSWORD:
            valid = secrets.compare_digest(password, ADMIN_PASSWORD)
        if valid:
            session["admin"] = True
            return redirect(safe_next(request.args.get("next")) if request.args.get("next") else url_for("dashboard"))
        flash("Неверный пароль. Попробуй ещё раз.", "error")
    return render_template("login.html")


@app.route(f"{ADMIN_PATH}/logout", methods=["POST"])
@admin_required
def logout():
    session.clear()
    return redirect(url_for("index"))


@app.route(ADMIN_PATH)
@admin_required
def dashboard():
    with db() as con:
        releases = con.execute("SELECT * FROM releases ORDER BY id DESC").fetchall()
    return render_template("admin.html", releases=releases)


@app.route(f"{ADMIN_PATH}/publish", methods=["POST"])
@admin_required
def publish():
    version = request.form.get("version", "").strip()
    notes = request.form.get("notes", "").strip()
    if not valid_version(version):
        flash("Укажи версию в формате 0.4 или 1.2.3.", "error")
        return redirect(url_for("dashboard"))
    if not notes:
        flash("Добавь описание изменений.", "error")
        return redirect(url_for("dashboard"))
    try:
        exe_name = save_upload("exe_file", version, "exe")
        zip_name = save_upload("zip_file", version, "zip")
        apk_name = save_upload("apk_file", version, "apk")
        ipa_name = save_upload("ipa_file", version, "ipa")
    except ValueError as exc:
        flash(str(exc), "error")
        return redirect(url_for("dashboard"))
    if not any((exe_name, zip_name, apk_name, ipa_name)):
        flash("Загрузи хотя бы один файл: EXE, ZIP, APK или IPA.", "error")
        return redirect(url_for("dashboard"))
    published = datetime.now(timezone.utc).isoformat(timespec="minutes")
    with db() as con:
        cur = con.execute(
            """INSERT INTO releases
               (version, notes, published_at, exe_file, zip_file, apk_file, ipa_file)
               VALUES(?,?,?,?,?,?,?)""",
            (version, notes, published, exe_name, zip_name, apk_name, ipa_name),
        )
        release_id = cur.lastrowid

    uploaded_files = [name for name in (exe_name, zip_name, apk_name, ipa_name) if name]
    github_url, mirror_error = mirror_release_to_github(version, notes, uploaded_files)
    if github_url:
        with db() as con:
            con.execute(
                "UPDATE releases SET github_release_url=? WHERE id=?",
                (github_url, release_id),
            )
        flash(f"Версия {version} опубликована на сайте и скопирована в GitHub!", "success")
    else:
        flash(
            f"Версия {version} опубликована на сайте. Резервная копия GitHub не создана: {mirror_error}",
            "warning",
        )
    return redirect(url_for("dashboard"))


@app.route(f"{ADMIN_PATH}/delete/<int:release_id>", methods=["POST"])
@admin_required
def delete_release(release_id):
    with db() as con:
        row = con.execute("SELECT * FROM releases WHERE id=?", (release_id,)).fetchone()
        if row:
            for key in ("exe_file", "zip_file", "apk_file", "ipa_file"):
                filename = row[key]
                if filename:
                    (UPLOAD_DIR / filename).unlink(missing_ok=True)
            con.execute("DELETE FROM releases WHERE id=?", (release_id,))
    flash("Релиз удалён.", "success")
    return redirect(url_for("dashboard"))


@app.errorhandler(413)
def too_large(_):
    return "Файл слишком большой. Уменьши файл или увеличь MAX_UPLOAD_MB.", 413


init_db()

if os.environ.get("RENDER") and not (ADMIN_PASSWORD or ADMIN_PASSWORD_HASH):
    raise RuntimeError("Set ADMIN_PASSWORD or ADMIN_PASSWORD_HASH in Render environment variables.")
