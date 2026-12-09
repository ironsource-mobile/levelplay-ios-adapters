//
//  ISBidMachineAdapter+Internal.h
//  ISBidMachineAdapter
//
//  Copyright © 2021-2025 Unity Technologies. All rights reserved.
//

#import "ISBidMachineAdapter.h"
#import "ISBidMachineConstants.h"
#import <BidMachine/BidMachine-Swift.h>

@interface ISBidMachineAdapter ()

@property (nonatomic, readonly, nullable) BidMachineInstance *bidMachineInstance;

- (nullable BidMachinePlacement *)placementWithId:(nullable NSString *)placementId;

// Bidding data collection
- (void)collectBiddingDataWithPlacementId:(nullable NSString *)placementId
                                 delegate:(nonnull id<ISBiddingDataDelegate>)delegate;

@end
