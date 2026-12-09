//
//  ISBidMachineAdapter.m
//  ISBidMachineAdapter
//
//  Copyright © 2021-2025 Unity Technologies. All rights reserved.
//

#import <Foundation/Foundation.h>
#import <BidMachine/BidMachine-Swift.h>
#import <IronSource/LevelPlayBaseAdapter.h>
#import <IronSource/ISLog.h>
#import <IronSource/ISMetaDataUtils.h>
#import <IronSource/ISConfigurations.h>
#import <IronSource/ISConcurrentMutableSet.h>
#import "ISBidMachineAdapter.h"
#import "ISBidMachineAdapter+Internal.h"
#import "ISBidMachineConstants.h"

@interface ISBidMachineConsentProvider : NSObject <BidMachineConsentProvider>

@property (nonatomic, strong, nullable) NSNumber *coppa;
@property (nonatomic, strong, nullable) NSNumber *gdprApplies;
@property (nonatomic, strong, nullable) NSNumber *gdprConsent;
@property (nonatomic, strong, nullable) NSNumber *nonPersonalized;
@property (nonatomic, copy, nullable) NSString *gppString;
@property (nonatomic, copy, nullable) NSArray<NSNumber *> *gppSids;

@end

@implementation ISBidMachineConsentProvider

@end

// Handle init callback for all adapter instances
static InitState initState = INIT_STATE_NONE;
static ISConcurrentMutableSet<ISNetworkInitializationDelegate> *initCallbackDelegates = nil;
static BidMachineInstance *sharedInstance = nil;
static ISBidMachineConsentProvider *consentProvider = nil;
static NSObject *consentLock = nil;

@interface ISBidMachineAdapter ()

@end

@implementation ISBidMachineAdapter

#pragma mark - LevelPlay Protocol Methods

- (NSString *)adapterVersion {
    return BidMachineAdapterVersion;
}

- (NSString *)networkSDKVersion {
    return BidMachineSdk.sdkVersion;
}

+ (NSString *)networkAdapterVersion {
    return BidMachineAdapterVersion;
}

#pragma mark - Initialization Methods And Callbacks

- (instancetype)init {
    self = [super init];
    if (self) {
        if (initCallbackDelegates == nil) {
            initCallbackDelegates = [ISConcurrentMutableSet<ISNetworkInitializationDelegate> set];
        }
        static dispatch_once_t consentOnceToken;
        dispatch_once(&consentOnceToken, ^{
            consentLock = [[NSObject alloc] init];
            consentProvider = [[ISBidMachineConsentProvider alloc] init];
        });
    }
    return self;
}

- (void)init:(ISAdData *)adData delegate:(id<ISNetworkInitializationDelegate>)delegate {

    NSString *sourceId = [adData getString:sourceIdKey];

    // Configuration Validation
    if (!sourceId || sourceId.length == 0) {
        NSString *errorMessage = [NSString stringWithFormat:logMissingParam, sourceIdKey];
        LogAdapterApi_Internal(logError, errorMessage);
        [delegate onInitDidFailWithErrorCode:ERROR_CODE_INIT_FAILED errorMessage:errorMessage];
        return;
    }

    if (initState == INIT_STATE_SUCCESS) {
        [delegate onInitDidSucceed];
        return;
    }

    // Add delegate to the init delegates only in case the initialization has not finished yet
    if ((initState == INIT_STATE_NONE || initState == INIT_STATE_IN_PROGRESS) && delegate) {
        [initCallbackDelegates addObject:delegate];
    }

    static dispatch_once_t initSdkOnceToken;
    dispatch_once(&initSdkOnceToken, ^{
        initState = INIT_STATE_IN_PROGRESS;

        LogAdapterDelegate_Internal(logSourceId, sourceId);

        BidMachineSdk.isLoggingEnabled = [ISConfigurations getConfigurations].adaptersDebug;

        BidMachineMediationInfo *mediationInfo = [[BidMachineMediationInfo alloc] initWithName:mediationName
                                                                                       version:[LevelPlay sdkVersion]
                                                                                adapterVersion:BidMachineAdapterVersion];
        BidMachineConfiguration *configuration = [[BidMachineConfiguration alloc] init];
        configuration.mediationInfo = mediationInfo;

        sharedInstance = [BidMachineSdk initializeWithSourceId:sourceId
                                                 configuration:configuration];
        [self initializationSuccess];
    });
}

- (void)initializationSuccess {
    LogAdapterDelegate_Internal(logInitSuccess);

    initState = INIT_STATE_SUCCESS;

    NSArray *initDelegatesList = initCallbackDelegates.allObjects;

    for (id<ISNetworkInitializationDelegate> initDelegate in initDelegatesList) {
        [initDelegate onInitDidSucceed];
    }

    [initCallbackDelegates removeAllObjects];
}

#pragma mark - Legal Methods

- (void)setMetaDataWithKey:(NSString *)key
                 andValues:(NSMutableArray *)values {
    if (values.count == 0) {
        return;
    }

    NSString *value = values[0];
    LogAdapterApi_Internal(logMetaDataSet, key, value);

    NSString *formattedValue = [ISMetaDataUtils formatValue:value
                                                    forType:(META_DATA_VALUE_BOOL)];
    if ([ISMetaDataUtils isValidMetaDataWithKey:key
                                           flag:metaDataCOPPAKey
                                       andValue:formattedValue]) {
        [self setCOPPAValue:[ISMetaDataUtils getMetaDataBooleanValue:formattedValue]];
    }
}

- (void)setConsent:(BOOL)consent {
    LogAdapterApi_Internal(logConsent, consent ? @"YES" : @"NO");
    @synchronized (consentLock) {
        consentProvider.gdprApplies = @YES;
        consentProvider.gdprConsent = @(consent);
        BidMachineSdk.consentProvider = consentProvider;
    }
}

- (void)setCOPPAValue:(BOOL)coppa {
    LogAdapterApi_Internal(logCOPPA, coppa ? @"YES" : @"NO");
    @synchronized (consentLock) {
        consentProvider.coppa = @(coppa);
        BidMachineSdk.consentProvider = consentProvider;
    }
}

#pragma mark - Helper Methods

- (BidMachineInstance *)bidMachineInstance {
    return sharedInstance;
}

- (BidMachinePlacement *)placementWithId:(NSString *)placementId {
    if (placementId.length == 0) {
        return nil;
    }
    return [[BidMachinePlacement alloc] initWithId:placementId extras:@{}];
}

- (void)collectBiddingDataWithPlacementId:(NSString *)placementId
                                 delegate:(id<ISBiddingDataDelegate>)delegate {

    // BidMachine token can only be fetched after successful initialization
    if (initState != INIT_STATE_SUCCESS || !sharedInstance) {
        LogAdapterApi_Internal(logTokenError);
        [delegate failureWithError:logTokenError];
        return;
    }

    BidMachinePlacement *placement = [self placementWithId:placementId];
    NSArray<BidMachinePlacement *> *placements = placement ? @[placement] : @[];

    [sharedInstance collectTokenWithPlacements:placements
                                    completion:^(NSString * _Nullable token, BidMachineError * _Nullable error) {
        if (!token) {
            NSString *errorMessage = error ? error.description : logTokenFailed;
            LogAdapterApi_Internal(logTokenFailed);
            [delegate failureWithError:errorMessage];
            return;
        }

        LogAdapterApi_Internal(logToken, token);
        NSDictionary *biddingDataDictionary = @{tokenKey: token};
        [delegate successWithBiddingData:biddingDataDictionary];
    }];
}

@end
