package com.gathin.tvhome;

import android.app.Activity;
import android.graphics.Color;
import android.view.Gravity;
import android.widget.FrameLayout;
import android.widget.TextView;

import org.json.JSONObject;

import java.io.ByteArrayOutputStream;
import java.io.InputStream;
import java.net.HttpURLConnection;
import java.net.URL;
import java.time.LocalDate;
import java.time.temporal.ChronoUnit;

/** Temperatur och en rad om vädret, uppe till höger. Data från Open-Meteo (ingen nyckel). */
final class Weather {
    private static final String URL_NOW = "https://api.open-meteo.com/v1/forecast"
            + "?latitude=57.72&longitude=13.09&current=temperature_2m,weather_code";

    static void attach(final Activity activity) {
        final TextView view = new TextView(activity);
        view.setTextColor(Color.WHITE);
        view.setTextSize(18);
        view.setGravity(Gravity.END);
        view.setShadowLayer(8f, 0f, 2f, 0x99000000);
        view.setFocusable(false);
        float dp = activity.getResources().getDisplayMetrics().density;
        FrameLayout.LayoutParams params = new FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.WRAP_CONTENT, FrameLayout.LayoutParams.WRAP_CONTENT,
                Gravity.TOP | Gravity.END);
        params.topMargin = Math.round(116 * dp);
        params.rightMargin = Math.round(48 * dp);
        activity.addContentView(view, params);
        refresh(activity, view);
        attachCountdown(activity, dp);
    }

    /** Nedräkning till Åre, under vädret. Försvinner efter avresedagen. */
    private static void attachCountdown(Activity activity, float dp) {
        final TextView view = new TextView(activity);
        view.setTextColor(Color.WHITE);
        view.setTextSize(22);
        view.setShadowLayer(8f, 0f, 2f, 0x99000000);
        view.setFocusable(false);
        FrameLayout.LayoutParams params = new FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.WRAP_CONTENT, FrameLayout.LayoutParams.WRAP_CONTENT,
                Gravity.TOP | Gravity.END);
        params.topMargin = Math.round(176 * dp);
        params.rightMargin = Math.round(48 * dp);
        activity.addContentView(view, params);
        final Runnable update = new Runnable() {
            @Override public void run() {
                long days = ChronoUnit.DAYS.between(LocalDate.now(), LocalDate.of(2027, 2, 5));
                view.setText(days > 1 ? days + " dagar till Åre"
                        : days == 1 ? "I morgon åker vi till Åre!"
                        : days == 0 ? "Idag åker vi till Åre!" : "");
                view.postDelayed(this, 60_000L);
            }
        };
        update.run();
    }

    private static void refresh(final Activity activity, final TextView view) {
        if (activity.isDestroyed()) return;
        new Thread(new Runnable() {
            @Override public void run() {
                String text = null;
                try {
                    text = fetch();
                } catch (Exception ignored) {
                    // Inget nät: behåll förra texten och försök igen.
                }
                final String result = text;
                activity.runOnUiThread(new Runnable() {
                    @Override public void run() {
                        if (result != null) view.setText(result);
                        view.postDelayed(new Runnable() {
                            @Override public void run() {
                                refresh(activity, view);
                            }
                        }, result != null ? 30 * 60_000L : 60_000L);
                    }
                });
            }
        }).start();
    }

    private static String fetch() throws Exception {
        HttpURLConnection c = (HttpURLConnection) new URL(URL_NOW).openConnection();
        c.setConnectTimeout(10_000);
        c.setReadTimeout(10_000);
        try (InputStream in = c.getInputStream()) {
            ByteArrayOutputStream out = new ByteArrayOutputStream();
            byte[] buf = new byte[1024];
            for (int n; (n = in.read(buf)) > 0 && out.size() < 65536; ) out.write(buf, 0, n);
            JSONObject now = new JSONObject(out.toString("UTF-8")).getJSONObject("current");
            int temp = (int) Math.round(now.getDouble("temperature_2m"));
            int code = now.getInt("weather_code");
            return (temp < 0 ? "\u2212" + (-temp) : String.valueOf(temp)) + "\u00b0\n" + phrase(temp, code);
        } finally {
            c.disconnect();
        }
    }

    private static String phrase(int temp, int code) {
        if (code >= 95) return "Åska! Mys inne";
        if ((code >= 71 && code <= 77) || code == 85 || code == 86) return "Snö! Fram med pulkan";
        if ((code >= 51 && code <= 67) || (code >= 80 && code <= 82)) return "Regnkläder på";
        if (temp < 0) return "Brr! Mössa på";
        if (temp < 10) return "Jacka på";
        if (temp < 20) return "Tröjväder";
        return "Shortsväder!";
    }
}
