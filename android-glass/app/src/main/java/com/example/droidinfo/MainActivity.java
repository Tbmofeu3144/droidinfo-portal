package com.example.droidinfo;

import android.app.Activity;
import android.app.ActivityManager;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.hardware.Sensor;
import android.hardware.SensorManager;
import android.os.BatteryManager;
import android.os.Build;
import android.os.Bundle;
import android.os.Environment;
import android.os.StatFs;
import android.util.DisplayMetrics;
import android.view.Gravity;
import android.view.View;
import android.view.WindowManager;
import android.widget.Button;
import android.widget.HorizontalScrollView;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import java.io.BufferedReader;
import java.io.FileReader;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;

public class MainActivity extends Activity {
    private final int bg=Color.rgb(7,14,25), panel=Color.argb(116,214,231,255), line=Color.argb(115,255,255,255), text=Color.rgb(242,247,255), muted=Color.rgb(183,198,218), lime=Color.rgb(193,246,117), blue=Color.rgb(133,202,255);
    private LinearLayout root, body, nav; private String page="Обзор";
    @Override public void onCreate(Bundle b){super.onCreate(b);getWindow().setStatusBarColor(Color.TRANSPARENT);getWindow().setNavigationBarColor(Color.TRANSPARENT);getWindow().getDecorView().setSystemUiVisibility(View.SYSTEM_UI_FLAG_LAYOUT_STABLE|View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN|View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION);build();}
    private int dp(float x){return (int)(x*getResources().getDisplayMetrics().density+.5f);}
    private GradientDrawable shape(int color,int radius){GradientDrawable d=new GradientDrawable(GradientDrawable.Orientation.TL_BR,new int[]{Color.argb(150,255,255,255),color,Color.argb(92,112,162,210)});d.setCornerRadius(dp(radius));d.setStroke(dp(1),line);return d;}
    private GradientDrawable backdrop(){GradientDrawable d=new GradientDrawable(GradientDrawable.Orientation.TL_BR,new int[]{Color.rgb(13,35,57),bg,Color.rgb(27,20,48)});d.setGradientType(GradientDrawable.LINEAR_GRADIENT);return d;}
    private TextView label(String s,int size,int color,boolean bold){TextView t=new TextView(this);t.setText(s);t.setTextSize(size);t.setTextColor(color);if(bold)t.setTypeface(Typeface.DEFAULT,Typeface.BOLD);return t;}
    private void build(){root=new LinearLayout(this);root.setOrientation(1);root.setBackground(backdrop());root.setPadding(dp(18),0,dp(18),0);setContentView(root);root.setOnApplyWindowInsetsListener((v,insets)->{root.setPadding(dp(18),insets.getSystemWindowInsetTop(),dp(18),insets.getSystemWindowInsetBottom());return insets;});root.requestApplyInsets();
        LinearLayout top=new LinearLayout(this);top.setGravity(Gravity.CENTER_VERTICAL);top.setPadding(0,dp(10),0,dp(10));TextView logo=label("Droid",19,text,true);TextView inf=label("Info",19,lime,true);top.addView(logo);top.addView(inf);TextView status=label("  ДИАГНОСТИКА УСТРОЙСТВА",9,muted,true);top.addView(status);root.addView(top,new LinearLayout.LayoutParams(-1,dp(54)));
        HorizontalScrollView hs=new HorizontalScrollView(this);hs.setHorizontalScrollBarEnabled(false);nav=new LinearLayout(this);nav.setOrientation(0);String[] tabs={"Обзор","Устройство","Система","Экран","Батарея","Датчики"};for(String tab:tabs){Button bt=new Button(this);bt.setText(tab);bt.setTextSize(12);bt.setAllCaps(false);bt.setTextColor(tab.equals(page)?lime:text);bt.setBackground(shape(tab.equals(page)?Color.argb(118,184,228,255):Color.argb(55,255,255,255),14));LinearLayout.LayoutParams p=new LinearLayout.LayoutParams(-2,dp(44));p.setMargins(0,0,dp(6),0);nav.addView(bt,p);bt.setOnClickListener(v->{page=tab;build();});}hs.addView(nav);root.addView(hs,new LinearLayout.LayoutParams(-1,dp(52)));
        ScrollView scroll=new ScrollView(this);body=new LinearLayout(this);body.setOrientation(1);body.setPadding(0,dp(10),0,dp(18));scroll.addView(body);root.addView(scroll,new LinearLayout.LayoutParams(-1,0,1));render();}
    private void card(String title,String[][] rows){LinearLayout box=new LinearLayout(this);box.setOrientation(1);box.setBackground(shape(panel,18));box.setElevation(dp(5));box.setPadding(dp(16),dp(14),dp(16),dp(10));LinearLayout.LayoutParams bp=new LinearLayout.LayoutParams(-1,-2);bp.setMargins(0,0,0,dp(13));body.addView(box,bp);TextView h=label(title,15,text,true);box.addView(h,new LinearLayout.LayoutParams(-1,-2));View divider=new View(this);divider.setBackgroundColor(line);LinearLayout.LayoutParams dl=new LinearLayout.LayoutParams(-1,dp(1));dl.setMargins(0,dp(9),0,dp(4));box.addView(divider,dl);
        for(String[] r:rows){LinearLayout row=new LinearLayout(this);row.setGravity(Gravity.CENTER_VERTICAL);row.setPadding(0,dp(8),0,dp(8));TextView k=label(r[0],13,muted,false);TextView v=label(r[1],13,r.length>2?lime:text,false);v.setGravity(Gravity.RIGHT);v.setMaxWidth(dp(230));v.setBreakStrategy(android.text.Layout.BREAK_STRATEGY_HIGH_QUALITY);row.addView(k,new LinearLayout.LayoutParams(0,-2,0.95f));row.addView(v,new LinearLayout.LayoutParams(0,-2,1.05f));box.addView(row);}}
    private String cpu(){try(BufferedReader r=new BufferedReader(new FileReader("/proc/cpuinfo"))){String s;while((s=r.readLine())!=null){String l=s.toLowerCase(Locale.US);if(l.startsWith("hardware")||l.startsWith("model name")||l.startsWith("processor")){String[] a=s.split(":",2);if(a.length>1&&!a[1].trim().isEmpty())return a[1].trim();}}}catch(Exception ignored){}return "Сведения ограничены Android";}
    private String fmt(long n){if(n<0)return "Недоступно";return String.format(Locale.getDefault(),"%.1f ГБ",n/1073741824.0);}
    private String[] battery(){Intent i=registerReceiver(null,new IntentFilter(Intent.ACTION_BATTERY_CHANGED));if(i==null)return new String[]{"Недоступно","Недоступно","Недоступно"};int level=i.getIntExtra(BatteryManager.EXTRA_LEVEL,-1),scale=i.getIntExtra(BatteryManager.EXTRA_SCALE,-1),status=i.getIntExtra(BatteryManager.EXTRA_STATUS,-1),temp=i.getIntExtra(BatteryManager.EXTRA_TEMPERATURE,-1);String charge=status==BatteryManager.BATTERY_STATUS_CHARGING||status==BatteryManager.BATTERY_STATUS_FULL?"Заряжается":"Не заряжается";return new String[]{level>=0&&scale>0?(level*100/scale)+"%":"Недоступно",charge,temp>=0?String.format(Locale.getDefault(),"%.1f °C",temp/10f):"Недоступно"};}
    private String resolution(){DisplayMetrics m=new DisplayMetrics();getWindowManager().getDefaultDisplay().getRealMetrics(m);return m.widthPixels+" × "+m.heightPixels+" px";}
    private String logicalResolution(){DisplayMetrics m=new DisplayMetrics();getWindowManager().getDefaultDisplay().getRealMetrics(m);return Math.round(m.widthPixels/m.density)+" × "+Math.round(m.heightPixels/m.density)+" dp";}
    private String windowResolution(){android.graphics.Rect r=new android.graphics.Rect();getWindow().getDecorView().getWindowVisibleDisplayFrame(r);float density=getResources().getDisplayMetrics().density;return Math.round(r.width()/density)+" × "+Math.round(r.height()/density)+" dp";}
    private void render(){String maker=Build.MANUFACTURER,model=Build.MODEL,device=Build.DEVICE;long total=0,avail=0;ActivityManager.MemoryInfo mi=new ActivityManager.MemoryInfo();((ActivityManager)getSystemService(ACTIVITY_SERVICE)).getMemoryInfo(mi);total=mi.totalMem;avail=mi.availMem;String[] bat=battery();SensorManager sm=(SensorManager)getSystemService(SENSOR_SERVICE);List<Sensor> sensors=sm.getSensorList(Sensor.TYPE_ALL);StringBuilder sensorNames=new StringBuilder();for(Sensor s:sensors){if(sensorNames.length()>0)sensorNames.append(" · ");sensorNames.append(s.getName());}
        if(page.equals("Обзор")){TextView over=label("ОБЗОР УСТРОЙСТВА",10,lime,true);body.addView(over);TextView title=label(model,23,text,true);LinearLayout.LayoutParams tp=new LinearLayout.LayoutParams(-1,-2);tp.setMargins(0,dp(5),0,dp(4));body.addView(title,tp);body.addView(label(maker+" · Android "+Build.VERSION.RELEASE+" · API "+Build.VERSION.SDK_INT,12,muted,false));card("▣  Устройство",new String[][]{{"Производитель",maker},{"Модель",model},{"Код устройства",device},{"Плата",Build.BOARD}});card("◈  Система",new String[][]{{"Android",Build.VERSION.RELEASE},{"Уровень API",String.valueOf(Build.VERSION.SDK_INT)},{"Сборка",Build.DISPLAY},{"Патч безопасности",Build.VERSION.SECURITY_PATCH}});card("▤  Экран",new String[][]{{"Физическое разрешение",resolution()},{"Логический размер",logicalResolution()},{"Окно приложения",windowResolution()},{"Плотность",getResources().getDisplayMetrics().densityDpi+" dpi"},{"Масштаб",String.format(Locale.getDefault(),"%.2f×",getResources().getDisplayMetrics().density)}});card("▰  Батарея",new String[][]{{"Заряд",bat[0]},{"Состояние",bat[1]},{"Температура",bat[2]}});card("⌁  Датчики",new String[][]{{"Найдено датчиков",String.valueOf(sensors.size())},{"Перечень",sensorNames.length()>0?sensorNames.toString():"Нет данных"}});}
        else if(page.equals("Устройство")){card("▣  Идентификация",new String[][]{{"Производитель",maker},{"Бренд",Build.BRAND},{"Модель",model},{"Код устройства",device},{"Продукт",Build.PRODUCT},{"Плата",Build.BOARD},{"Аппаратная платформа",Build.HARDWARE},{"Отпечаток сборки",Build.FINGERPRINT}});card("◉  Процессор",new String[][]{{"Сведения CPU",cpu()},{"Архитектуры",android.os.Build.SUPPORTED_ABIS.length>0?join(Build.SUPPORTED_ABIS):"Недоступно"},{"Ядер CPU",String.valueOf(Runtime.getRuntime().availableProcessors())},{"Память всего",fmt(total)},{"Свободная память",fmt(avail)}});StatFs fs=new StatFs(Environment.getDataDirectory().getPath());card("▤  Хранилище",new String[][]{{"Общий объём",fmt(fs.getTotalBytes())},{"Свободно",fmt(fs.getAvailableBytes())}});}
        else if(page.equals("Система")){card("◈  Android",new String[][]{{"Версия",Build.VERSION.RELEASE},{"API level",String.valueOf(Build.VERSION.SDK_INT)},{"Кодовое имя",Build.VERSION.CODENAME},{"Патч безопасности",Build.VERSION.SECURITY_PATCH},{"Загрузчик",Build.BOOTLOADER},{"Сборка",Build.DISPLAY},{"Время загрузки",android.text.format.DateFormat.format("yyyy-MM-dd HH:mm",System.currentTimeMillis()-android.os.SystemClock.elapsedRealtime()).toString()}});card("⌘  Среда",new String[][]{{"Язык",Locale.getDefault().toLanguageTag()},{"Часовой пояс",java.util.TimeZone.getDefault().getID()},{"Java VM",System.getProperty("java.vm.name")},{"Ядер CPU",String.valueOf(Runtime.getRuntime().availableProcessors())}});}
        else if(page.equals("Экран")){DisplayMetrics m=new DisplayMetrics();getWindowManager().getDefaultDisplay().getRealMetrics(m);card("▤  Дисплей",new String[][]{{"Физическое разрешение",resolution()},{"Логическое разрешение",logicalResolution()},{"Окно приложения",windowResolution()},{"Плотность",m.densityDpi+" dpi"},{"Масштаб",String.format(Locale.getDefault(),"%.2f×",m.density)},{"Размер шрифта",String.format(Locale.getDefault(),"%.2f×",m.scaledDensity)},{"Глубина цвета",getColorDepth()},{"Частота обновления",String.format(Locale.getDefault(),"%.0f Гц",getWindowManager().getDefaultDisplay().getRefreshRate())},{"Ориентация",getResources().getConfiguration().orientation==2?"Альбомная":"Портретная"}});}
        else if(page.equals("Батарея")){card("▰  Аккумулятор",new String[][]{{"Уровень заряда",bat[0]},{"Состояние",bat[1]},{"Температура батареи",bat[2]},{"Технология",batteryTech()},{"Ёмкость", "Скрыта производителем / системной прошивкой"}});}
        else{ArrayList<String[]> rs=new ArrayList<>();rs.add(new String[]{"Всего датчиков",String.valueOf(sensors.size()),"yes"});for(Sensor s:sensors)rs.add(new String[]{s.getName(),s.getVendor()+" · версия "+s.getVersion()});for(String[] r:rs)card("⌁  Сенсор",new String[][]{r});}
    }
    private String join(String[] a){StringBuilder b=new StringBuilder();for(String x:a){if(b.length()>0)b.append(", ");b.append(x);}return b.toString();}
    private String getColorDepth(){try{android.graphics.PixelFormat i=new android.graphics.PixelFormat();android.view.Display d=getWindowManager().getDefaultDisplay();android.graphics.PixelFormat.getPixelFormatInfo(d.getPixelFormat(),i);return i.bitsPerPixel+" bit";}catch(Exception e){return "Недоступно";}}
    private String batteryTech(){Intent i=registerReceiver(null,new IntentFilter(Intent.ACTION_BATTERY_CHANGED));return i==null?"Недоступно":i.getStringExtra(BatteryManager.EXTRA_TECHNOLOGY);}
}




