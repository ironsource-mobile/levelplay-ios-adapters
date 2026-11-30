//
//  ISLineBannerDelegate.h
//  ISLineAdapter
//
//  Copyright © 2021-2025 Unity Technologies. All rights reserved.
//

#import <Foundation/Foundation.h>
#import <FiveAd/FiveAd.h>

@protocol ISBannerAdDelegate;

@interface ISLineBannerDelegate : NSObject <FADCustomLayoutEventListener>

@property (nonatomic, weak) id<ISBannerAdDelegate> delegate;

- (instancetype)initWithDelegate:(id<ISBannerAdDelegate>)delegate;

@end
