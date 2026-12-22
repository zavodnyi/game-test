package ru.klats.caravan;

import android.app.Activity;
import android.os.Handler;
import android.os.Looper;
import com.yandex.mobile.ads.common.AdRequest;
import com.yandex.mobile.ads.common.InitializationListener;
import com.yandex.mobile.ads.common.YandexAds;
import com.yandex.mobile.ads.rewarded.*;
import java.util.ArrayList;
import java.util.List;
import org.junit.Test;
import org.mockito.ArgumentCaptor;
import static org.junit.Assert.*;
import static org.mockito.Mockito.*;

public class RewardedVideoTest {
    @Test public void actualControllerWithSimulatedSdkCallbacks() {
        var host = mock(Activity.class);
        doAnswer(call -> { call.getArgument(0, Runnable.class).run(); return null; })
            .when(host).runOnUiThread(any());
        List<String> outcomes = new ArrayList<>();
        List<RewardedAdLoadListener> loads = new ArrayList<>();
        try (var looper = mockStatic(Looper.class);
             var handlers = mockConstruction(Handler.class);
             var sdk = mockStatic(YandexAds.class);
             var builder = mockConstruction(AdRequest.Builder.class);
             var loaders = mockConstruction(RewardedAdLoader.class, (loader, context) ->
                doAnswer(call -> { loads.add(call.getArgument(1)); return null; })
                    .when(loader).loadAd(any(), any(RewardedAdLoadListener.class)))) {
            sdk.when(() -> YandexAds.initialize(any(), any(InitializationListener.class)))
                .thenAnswer(call -> { call.getArgument(1, InitializationListener.class).onInitializationCompleted(); return null; });
            RewardedVideo video = new RewardedVideo(host, "demo-rewarded-yandex");
            video.onResume();
            video.request(outcomes::add);
            assertEquals(1, loads.size());
            var ad = mock(RewardedAd.class);
            loads.get(0).onAdLoaded(ad);
            verify(ad).show(host);
            var events = ArgumentCaptor.forClass(RewardedAdEventListener.class);
            verify(ad).setAdEventListener(events.capture());
            var first = events.getValue();
            first.onAdShown();
            video.onPause(); // Android opens a separate activity on top of the game.
            first.onAdClicked();
            first.onAdImpression(null);
            first.onRewarded(null);
            first.onRewarded(null);
            assertTrue(outcomes.isEmpty());
            first.onAdDismissed();
            first.onAdDismissed();
            assertEquals(List.of("earned"), outcomes);

            video.onResume();
            video.request(outcomes::add);
            var secondAd = mock(RewardedAd.class);
            loads.get(1).onAdLoaded(secondAd);
            verify(secondAd).setAdEventListener(events.capture());
            first.onAdDismissed();
            events.getValue().onAdDismissed();
            events.getValue().onRewarded(null);
            assertEquals(List.of("earned", "skipped"), outcomes);

            video.request(outcomes::add);
            video.request(outcomes::add);
            assertEquals(3, loads.size());
            loads.get(2).onAdFailedToLoad(null);
            video.request(outcomes::add);
            video.onPause(); // The player left before loading completed.
            var late = mock(RewardedAd.class);
            loads.get(3).onAdLoaded(late);
            verifyNoInteractions(late);
            assertEquals(List.of("earned", "skipped", "unavailable", "unavailable", "unavailable"), outcomes);
            video.onResume();
            video.request(outcomes::add);
            video.destroy();
            loads.get(4).onAdLoaded(late);
            verifyNoInteractions(late);
            assertEquals(5, outcomes.size());
        }
    }
}
