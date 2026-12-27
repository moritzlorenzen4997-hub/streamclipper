package de.schattenklinge.spiel;

import android.app.Activity;
import android.content.res.AssetManager;
import android.os.Bundle;
import android.speech.tts.TextToSpeech;
import android.speech.tts.Voice;
import android.util.Log;
import android.view.View;
import android.view.WindowManager;
import android.webkit.ConsoleMessage;
import android.webkit.JavascriptInterface;
import android.webkit.RenderProcessGoneDetail;
import android.webkit.WebChromeClient;
import android.webkit.WebResourceRequest;
import android.webkit.WebResourceResponse;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import java.io.ByteArrayInputStream;
import java.io.IOException;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.Locale;
import java.util.Map;

/** Zeigt das Spiel im Vollbild. Alle Dateien kommen aus der App selbst, das Spiel braucht kein Internet. */
public class MainActivity extends Activity {
  private static final String HOST = "schattenklinge.app", TAG = "Schattenklinge";
  private WebView web;
  private TextToSpeech tts;
  private volatile boolean stimme;

  @Override protected void onCreate(Bundle b) {
    super.onCreate(b);
    getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
    WebView.setWebContentsDebuggingEnabled(BuildConfig.DEBUG);
    tts = new TextToSpeech(this, s -> { if (s == TextToSpeech.SUCCESS) { int r = tts.setLanguage(Locale.GERMAN); stimme = r >= TextToSpeech.LANG_AVAILABLE; } });
    starten();
  }

  private void starten() {
    web = new WebView(this);
    web.setBackgroundColor(0xFF17151F);
    web.setOverScrollMode(View.OVER_SCROLL_NEVER);
    WebSettings s = web.getSettings();
    s.setJavaScriptEnabled(true);
    s.setDomStorageEnabled(true);
    s.setMediaPlaybackRequiresUserGesture(false);
    s.setAllowFileAccess(false);
    s.setAllowContentAccess(false);
    s.setTextZoom(100);
    web.addJavascriptInterface(new Bruecke(), "SKApp");
    web.setWebChromeClient(new WebChromeClient() {
      @Override public boolean onConsoleMessage(ConsoleMessage m) { Log.i(TAG, m.messageLevel() + " " + m.message()); return true; }
    });
    web.setWebViewClient(new WebViewClient() {
      @Override public WebResourceResponse shouldInterceptRequest(WebView v, WebResourceRequest r) { return datei(r); }
      @Override public boolean shouldOverrideUrlLoading(WebView v, WebResourceRequest r) { return !HOST.equals(r.getUrl().getHost()); }
      // Geht dem Handy der Grafikspeicher aus, lädt das Spiel neu statt abzustürzen
      @Override public boolean onRenderProcessGone(WebView v, RenderProcessGoneDetail d) { Log.w(TAG, "Anzeige neu gestartet"); v.destroy(); starten(); return true; }
    });
    setContentView(web);
    vollbild();
    web.loadUrl("https://" + HOST + "/index.html");
  }

  private WebResourceResponse datei(WebResourceRequest r) {
    String p = r.getUrl().getPath();
    if (!HOST.equals(r.getUrl().getHost()) || p == null || p.contains("..")) return fehlt();
    if (p.equals("/")) p = "/index.html";
    try {
      WebResourceResponse a = new WebResourceResponse(typ(p), p.matches(".*\\.(html|css|js)$") ? "utf-8" : null, getAssets().open("www" + p, AssetManager.ACCESS_STREAMING));
      a.setResponseHeaders(Map.of("Cache-Control", "no-cache"));
      return a;
    } catch (IOException e) { return fehlt(); }
  }

  private static WebResourceResponse fehlt() { return new WebResourceResponse("text/plain", "utf-8", 404, "Not Found", Map.of(), new ByteArrayInputStream(new byte[0])); }

  private static String typ(String p) {
    switch (p.substring(p.lastIndexOf('.') + 1)) {
      case "html": return "text/html"; case "js": return "text/javascript"; case "css": return "text/css";
      case "jpg": return "image/jpeg"; case "webp": return "image/webp"; case "png": return "image/png";
      case "woff2": return "font/woff2"; default: return "text/plain";
    }
  }

  private void vollbild() {
    getWindow().getDecorView().setSystemUiVisibility(View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY | View.SYSTEM_UI_FLAG_FULLSCREEN | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION | View.SYSTEM_UI_FLAG_LAYOUT_STABLE | View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN | View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION);
  }

  @Override public void onWindowFocusChanged(boolean f) { super.onWindowFocusChanged(f); if (f) vollbild(); }
  @Override protected void onPause() { super.onPause(); if (tts != null) tts.stop(); web.onPause(); }
  @Override protected void onResume() { super.onResume(); web.onResume(); vollbild(); }
  @Override protected void onDestroy() { if (tts != null) tts.shutdown(); web.destroy(); super.onDestroy(); }

  // Zurück-Taste: Menü auf und zu, im Titelbild App in den Hintergrund
  @Override public void onBackPressed() {
    web.evaluateJavascript("window.SKBack?window.SKBack():false", r -> { if (!"true".equals(r)) moveTaskToBack(true); });
  }

  /** Vorlesen über die Stimme des Handys. */
  private class Bruecke {
    @JavascriptInterface public void speak(String t, float hoehe, float tempo, int frau, int nr) {
      if (!stimme) return;
      try {
        List<Voice> l = new ArrayList<>();
        for (Voice v : tts.getVoices()) if ("de".equals(v.getLocale().getLanguage()) && !v.isNetworkConnectionRequired() && !v.getFeatures().contains(TextToSpeech.Engine.KEY_FEATURE_NOT_INSTALLED)) l.add(v);
        // Google-Stimmen tragen kein Geschlecht im Namen, nur diese Kürzel sind bekannt
        List<Voice> p = new ArrayList<>();
        for (Voice v : l) if (v.getName().matches(frau == 1 ? ".*-(dea|nfh|deg)-.*" : ".*-(deb|ded)-.*")) p.add(v);
        List<Voice> w = p.isEmpty() ? l : p;
        if (!w.isEmpty()) { Collections.sort(w, (a, b) -> a.getName().compareTo(b.getName())); tts.setVoice(w.get(Math.floorMod(nr, w.size()))); }
      } catch (Exception e) { Log.w(TAG, "Stimme", e); }
      tts.setPitch(hoehe); tts.setSpeechRate(tempo);
      tts.speak(t, TextToSpeech.QUEUE_FLUSH, null, "sk");
    }
    @JavascriptInterface public void hush() { if (stimme) tts.stop(); }
  }
}
