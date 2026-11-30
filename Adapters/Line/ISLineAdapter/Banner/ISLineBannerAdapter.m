//
//  ISLineBannerAdapter.m
//  ISLineAdapter
//
//  Copyright © 2021-2025 Unity Technologies. All rights reserved.
//

#import <IronSource/ISError.h>
#import <IronSource/ISLog.h>
#import "ISLineBannerAdapter.h"
#import "ISLineBannerDelegate.h"
#import "ISLineAdapter+Internal.h"

@interface ISLineBannerAdapter ()

@property (nonatomic, strong) FADAdViewCustomLayout *bannerAdView;
@property (nonatomic, strong) FADAdLoader *bannerAdLoader;
@property (nonatomic, strong) ISLineBannerDelegate *bannerAdDelegate;

@end

@implementation ISLineBannerAdapter

#pragma mark - Banner Methods

- (void)loadAdWithAdData:(ISAdData *)adData
          viewController:(UIViewController *)viewController
                    size:(ISBannerSize *)size
                delegate:(id<ISBannerAdDelegate>)delegate {
    NSString *appId = [adData getString:appIdKey];
    NSString *slotId = [adData getString:slotIdKey];
    LogAdapterApi_Internal(logAppIdAndSlotId, appId, slotId);

    if (!appId || appId.length == 0) {
        NSString *errorMessage = [NSString stringWithFormat:logMissingParam, appIdKey];
        LogAdapterApi_Internal(logError, errorMessage);
        [delegate adDidFailToLoadWithErrorType:ISAdapterErrorTypeInternal
                                     errorCode:ISAdapterErrorMissingParams
                                  errorMessage:errorMessage];
        return;
    }

    if (!slotId || slotId.length == 0) {
        NSString *errorMessage = [NSString stringWithFormat:logMissingParam, slotIdKey];
        LogAdapterApi_Internal(logError, errorMessage);
        [delegate adDidFailToLoadWithErrorType:ISAdapterErrorTypeInternal
                                     errorCode:ISAdapterErrorMissingParams
                                  errorMessage:errorMessage];
        return;
    }

    CGSize bannerSize = [self getBannerSize:size];
    if (CGSizeEqualToSize(bannerSize, CGSizeZero)) {
        NSError *error = [ISError errorWithDomain:networkName
                                             code:ERROR_BN_UNSUPPORTED_SIZE
                                         userInfo:@{NSLocalizedDescriptionKey:logUnsupportedBannerSize}];
        LogAdapterApi_Internal(logError, error);
        [delegate adDidFailToLoadWithErrorType:ISAdapterErrorTypeInternal
                                     errorCode:error.code
                                  errorMessage:error.localizedDescription];
        return;
    }

    ISLineAdapter *adapter = (ISLineAdapter *)[self getNetworkAdapter];

    if (!adapter) {
        LogAdapterApi_Internal(logError, logAdapterNil);
        [delegate adDidFailToLoadWithErrorType:ISAdapterErrorTypeInternal
                                     errorCode:ISAdapterErrorInternal
                                  errorMessage:logAdapterNil];
        return;
    }

    self.bannerAdDelegate = [[ISLineBannerDelegate alloc] initWithDelegate:delegate];
    self.bannerAdLoader = [adapter getAdLoader:appId];

    if (self.bannerAdLoader == nil) {
        LogAdapterApi_Internal(logError, logAdLoaderNil);
        [delegate adDidFailToLoadWithErrorType:ISAdapterErrorTypeInternal
                                     errorCode:ERROR_CODE_GENERIC
                                  errorMessage:logAdLoaderNil];
        return;
    }

    FADBidData *bidData = [[FADBidData alloc] initWithBidResponse:adData.serverData
                                                    withWatermark:nil];

    __weak ISLineBannerAdapter *weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{
        [self.bannerAdLoader loadBannerAdWithBidData:bidData
                                    withInitialWidth:bannerSize.width
                                    withLoadCallback:^(FADAdViewCustomLayout *_Nullable ad, NSError *_Nullable error) {
            __typeof__(self) strongSelf = weakSelf;
            if (!strongSelf) {
                return;
            }

            if (error) {
                LogAdapterDelegate_Internal(logError, error.localizedDescription);
                ISAdapterErrorType errorType = (error.code == lineNoFillErrorCode) ? ISAdapterErrorTypeNoFill : ISAdapterErrorTypeInternal;
                [delegate adDidFailToLoadWithErrorType:errorType
                                             errorCode:error.code
                                          errorMessage:error.localizedDescription];
                return;
            }

            if (!ad) {
                LogAdapterDelegate_Internal(logError, logNoAd);
                [delegate adDidFailToLoadWithErrorType:ISAdapterErrorTypeNoFill
                                             errorCode:ERROR_CODE_GENERIC
                                          errorMessage:logNoAd];
                return;
            }

            strongSelf.bannerAdView = ad;
            [strongSelf.bannerAdView setEventListener:strongSelf.bannerAdDelegate];
            [strongSelf.bannerAdView enableSound:NO];
            CGFloat adHeight = ad.frame.size.height > 0 ? ad.frame.size.height : bannerSize.height;
            strongSelf.bannerAdView.frame = CGRectMake(0, 0, bannerSize.width, adHeight);
            [delegate adDidLoadWithView:strongSelf.bannerAdView];
        }];
    });
}

- (void)destroyAdWithAdData:(ISAdData *)adData {
    LogAdapterApi_Internal(logCallbackEmpty);

    dispatch_async(dispatch_get_main_queue(), ^{
        [self.bannerAdView setEventListener:nil];
        self.bannerAdView = nil;
        self.bannerAdDelegate = nil;
        self.bannerAdLoader = nil;
    });
}

#pragma mark - Helper Methods

- (void)collectBiddingDataWithAdData:(ISAdData *)adData
                            delegate:(id<ISBiddingDataDelegate>)delegate {
    ISLineAdapter *adapter = (ISLineAdapter *)[self getNetworkAdapter];

    if (!adapter) {
        LogAdapterApi_Internal(logError, logAdapterNil);
        [delegate failureWithError:logAdapterNil];
        return;
    }

    [adapter collectBiddingDataWithDelegate:delegate
                                      appId:[adData getString:appIdKey]
                                     slotId:[adData getString:slotIdKey]];
}

- (CGSize)getBannerSize:(ISBannerSize *)size {
    if ([size.sizeDescription isEqualToString:sizeBanner]) {
        return CGSizeMake(bannerWidth, bannerHeight);
    } else if ([size.sizeDescription isEqualToString:sizeRectangle]) {
        return CGSizeMake(rectangleWidth, rectangleHeight);
    } else if ([size.sizeDescription isEqualToString:sizeSmart]) {
        return CGSizeMake(bannerWidth, bannerHeight);
    }
    return CGSizeZero;
}

@end
