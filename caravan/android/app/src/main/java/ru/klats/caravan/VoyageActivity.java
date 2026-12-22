package ru.klats.caravan;

import android.app.Activity;
import org.godotengine.godot.Godot;
import org.godotengine.godot.GodotActivity;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;
import java.util.Collections;
import java.util.Set;

public final class VoyageActivity extends GodotActivity {
    @Override public Set<GodotPlugin> getHostPlugins(Godot engine) {
        return Collections.singleton(new BonusPlugin(engine, this));
    }

    private static final String RESULT = "video_result";
    public static final class BonusPlugin extends GodotPlugin {
        private final RewardedVideo video;
        private boolean destroyed;

        BonusPlugin(Godot engine, Activity activity) {
            super(engine);
            video = new RewardedVideo(activity, BuildConfig.REWARD_UNIT);
        }
        @Override public String getPluginName() { return "CaravanBonus"; }
        @Override public Set<SignalInfo> getPluginSignals() {
            return Collections.singleton(new SignalInfo(RESULT, String.class));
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
