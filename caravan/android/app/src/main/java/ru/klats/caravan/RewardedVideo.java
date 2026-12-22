package ru.klats.caravan;

import android.app.Activity;
import android.os.Handler;
import android.os.Looper;
import com.yandex.mobile.ads.common.AdError;
import com.yandex.mobile.ads.common.AdRequest;
import com.yandex.mobile.ads.common.AdRequestError;
import com.yandex.mobile.ads.common.ImpressionData;
import com.yandex.mobile.ads.common.YandexAds;
import com.yandex.mobile.ads.rewarded.Reward;
import com.yandex.mobile.ads.rewarded.RewardedAd;
import com.yandex.mobile.ads.rewarded.RewardedAdEventListener;
import com.yandex.mobile.ads.rewarded.RewardedAdLoadListener;
import com.yandex.mobile.ads.rewarded.RewardedAdLoader;
import java.util.function.Consumer;

// One voluntary request at a time. Never reuse an ad, and ignore callbacks
// from an older attempt after cancellation, timeout or Activity destruction.
final class RewardedVideo {
    private final Activity host;
    private final String unit;
    private final Handler timer = new Handler(Looper.getMainLooper());
    private RewardedAdLoader loader;
    private Attempt active;
    private boolean foreground;

    RewardedVideo(Activity host, String unit) {
        this.host = host;
        this.unit = unit;
    }

    void onResume() { foreground = true; }
    void onPause() {
        foreground = false;
        if (active != null && active.ad == null) active.finish("unavailable");
    }
    void destroy() {
        active = null;
        timer.removeCallbacksAndMessages(null);
        if (loader != null) loader.cancelLoading();
        loader = null;
    }

    void request(Consumer<String> complete) {
        if (active != null || !foreground || unit.isEmpty() || host.isFinishing()) {
            complete.accept("unavailable");
            return;
        }
        Attempt next = new Attempt(complete);
        active = next;
        timer.postDelayed(() -> next.finish("unavailable"), 15000);
        try {
            if (loader != null) next.load();
            else {
                YandexAds.setLocationTracking(false);
                YandexAds.setUserConsent(false);
                YandexAds.setAgeRestricted(true);
                YandexAds.setAppAdAnalyticsReporting(false);
                YandexAds.initialize(host.getApplicationContext(), () -> host.runOnUiThread(next::load));
            }
        } catch (RuntimeException e) {
            next.finish("unavailable");
        }
    }

    private final class Attempt implements RewardedAdLoadListener, RewardedAdEventListener {
        private final Consumer<String> result;
        private RewardedAd ad;
        private boolean rewarded;

        Attempt(Consumer<String> result) { this.result = result; }

        void load() {
            if (active != this) return;
            try {
                if (loader == null) loader = new RewardedAdLoader(host);
                loader.loadAd(new AdRequest.Builder(unit).build(), this);
            } catch (RuntimeException e) {
                finish("unavailable");
            }
        }

        @Override public void onAdLoaded(RewardedAd loaded) {
            if (active != this || ad != null) return;
            if (!foreground || host.isFinishing()) {
                finish("unavailable");
                return;
            }
            ad = loaded;
            timer.removeCallbacksAndMessages(null);
            timer.postDelayed(() -> finish("unavailable"), 180000);
            try {
                ad.setAdEventListener(this);
                ad.show(host);
            } catch (RuntimeException e) {
                finish("unavailable");
            }
        }
        @Override public void onRewarded(Reward reward) { rewarded = true; }
        @Override public void onAdDismissed() { finish(rewarded ? "earned" : "skipped"); }
        @Override public void onAdFailedToShow(AdError error) { finish("unavailable"); }
        @Override public void onAdFailedToLoad(AdRequestError error) { finish("unavailable"); }
        @Override public void onAdClicked() {}
        @Override public void onAdShown() {}
        @Override public void onAdImpression(ImpressionData data) {}

        private void finish(String outcome) {
            if (active != this) return;
            active = null;
            timer.removeCallbacksAndMessages(null);
            if (ad != null) ad.setAdEventListener(null);
            else if (loader != null) loader.cancelLoading();
            result.accept(outcome);
        }
    }
}
