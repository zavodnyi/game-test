package ru.klats.caravan;

import android.app.Activity;
import android.os.Process;
import android.os.SystemClock;
import android.util.Log;
import org.godotengine.godot.Godot;
import org.godotengine.godot.GodotActivity;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.Set;

public final class VoyageActivity extends GodotActivity {
    // This host loads a resource pack without Godot's APK launcher flags.
    // Ask Godot to keep Android's navigation buttons off the playfield.
    @Override public List<String> getCommandLine() {
        List<String> args = new ArrayList<>(super.getCommandLine());
        if (!args.contains("--fullscreen")) args.add("--fullscreen");
        return args;
    }

    @Override public void onWindowFocusChanged(boolean hasFocus) {
        super.onWindowFocusChanged(hasFocus);
        if (hasFocus) enterPlayfield();
    }

    @Override public void onGodotSetupCompleted() {
        super.onGodotSetupCompleted();
        runOnUiThread(this::enterPlayfield);
    }

    private void enterPlayfield() {
        // On Android 15 the window may still show the navigation bar when
        // Godot already considers itself fullscreen. Reapply the insets
        // after setup and on return from background or a rewarded video.
        Godot engine = getGodot();
        if (engine != null && hasWindowFocus() && !isFinishing() && !isDestroyed()) {
            engine.enableImmersiveMode(true, true);
        }
    }

    @Override public Set<GodotPlugin> getHostPlugins(Godot engine) {
        return Collections.singleton(new BonusPlugin(engine, this));
    }

    private static final String RESULT = "video_result";
    public static final class BonusPlugin extends GodotPlugin {
        private final Activity host;
        private final RewardedVideo video;
        private boolean destroyed;

        BonusPlugin(Godot engine, Activity activity) {
            super(engine);
            host = activity;
            video = new RewardedVideo(activity, BuildConfig.REWARD_UNIT);
        }
        @Override public String getPluginName() { return "CaravanBonus"; }
        @Override public Set<SignalInfo> getPluginSignals() {
            return Collections.singleton(new SignalInfo(RESULT, String.class));
        }
        // Called once after Godot submits the interactive port frame.
        @UsedByGodot public void port_ready() {
            if (BuildConfig.DEBUG) {
                Log.i("CaravanStartup", "port_ready process_ms=" +
                        (SystemClock.elapsedRealtime() - Process.getStartElapsedRealtime()));
            }
            runOnUiThread(() -> {
                if (!destroyed && !host.isFinishing() && !host.isDestroyed()) host.reportFullyDrawn();
            });
        }
        @UsedByGodot public boolean test_mode() { return BuildConfig.DEBUG; }
        @UsedByGodot public void request_video() {
            runOnUiThread(() -> {
                if (!destroyed) video.request(status -> emitSignal(RESULT, status));
            });
        }
        @Override public void onMainResume() { video.onResume(); }
        @Override public void onMainPause() { video.onPause(); }
        @Override public void onMainDestroy() {
            destroyed = true;
            video.destroy();
        }
    }
}
