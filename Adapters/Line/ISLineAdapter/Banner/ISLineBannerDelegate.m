//
//  ISLineBannerDelegate.m
//  ISLineAdapter
//
//  Copyright © 2021-2025 Unity Technologies. All rights reserved.
//

#import <IronSource/ISBannerAdDelegate.h>
#import <IronSource/ISLog.h>
#import "ISLineBannerDelegate.h"
#import "ISLineConstants.h"

@implementation ISLineBannerDelegate

- (instancetype)initWithDelegate:(id<ISBannerAdDelegate>)delegate {
    self = [super init];
    if (self) {
        _delegate = delegate;
    }
    return self;
}

- (void)fiveCustomLayoutAd:(nonnull FADAdViewCustomLayout *)ad
didFailedToShowAdWithError:(FADErrorCode)errorCode {
    LogAdapterDelegate_Internal(logError, @(errorCode));
    [self.delegate adDidFailToShowWithErrorCode:errorCode
                                   errorMessage:[NSString stringWithFormat:logShowFailed, networkName]];
}

- (void)fiveCustomLayoutAdDidImpression:(nonnull FADAdViewCustomLayout *)ad {
    LogAdapterDelegate_Internal(logCallbackEmpty);
    [self.delegate adDidOpen];
}

- (void)fiveCustomLayoutAdDidClick:(nonnull FADAdViewCustomLayout *)ad {
    LogAdapterDelegate_Internal(logCallbackEmpty);
    [self.delegate adDidClick];
}

- (void)fiveCustomLayoutAdViewDidRemove:(nonnull FADAdViewCustomLayout *)ad {
    LogAdapterDelegate_Internal(logCallbackEmpty);
}

- (void)fiveCustomLayoutAdDidPlay:(nonnull FADAdViewCustomLayout *)ad {
    LogAdapterDelegate_Internal(logCallbackEmpty);
}

- (void)fiveCustomLayoutAdDidPause:(nonnull FADAdViewCustomLayout *)ad {
    LogAdapterDelegate_Internal(logCallbackEmpty);
}

- (void)fiveCustomLayoutAdDidViewThrough:(nonnull FADAdViewCustomLayout *)ad {
    LogAdapterDelegate_Internal(logCallbackEmpty);
}

@end
