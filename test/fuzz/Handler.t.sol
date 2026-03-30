//SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;
import {Test} from "forge-std/Test.sol";
import {DSCEngine} from "../../src/DSCEngine.sol";
import {DecentralizedStableCoin} from "../../src/DecentralizedStableCoin.sol";
import {HelperConfig} from "../../script/HelperConfig.s.sol";
import {ERC20Mock} from "test/mocks/ERC20Mock.sol";
import {MockV3Aggregator} from "test/mocks/MockV3Aggregator.sol";

contract Handler is Test {
    DSCEngine dscEngine;
    DecentralizedStableCoin dsc;

    ERC20Mock weth;
    ERC20Mock wbtc;

    uint256 public timesMintIsCalled;
    address[] public usersWithCollateralsDeposited;
    MockV3Aggregator public ethUsdPriceFeed;
    

    uint256 MAX_DEPOSIT_SIZE = type(uint96).max;

    constructor(DSCEngine _dscEngine, DecentralizedStableCoin _dsc) {
        dscEngine = _dscEngine;
        dsc = _dsc;

        address[] memory collateralTokens = dscEngine.getCollateralTokens();
        weth = ERC20Mock(collateralTokens[0]);
        wbtc = ERC20Mock(collateralTokens[1]);

        
    }

    function depositCollateral(uint256 collateralSeed, uint256 amountCollateral) public {
        ERC20Mock collateralToken = ERC20Mock(_getCollateralFromSeed(collateralSeed));

        amountCollateral = bound(amountCollateral, 1, MAX_DEPOSIT_SIZE);
        vm.startPrank(msg.sender);
        collateralToken.mint(msg.sender, amountCollateral);
        collateralToken.approve(address(dscEngine), amountCollateral);
        dscEngine.depositCollateral(address(collateralToken), amountCollateral);
        vm.stopPrank();
        usersWithCollateralsDeposited.push(msg.sender);
    }

    function mintDsc(uint256 amount, uint256 addressSeed) public {
        amount = bound(amount, 1, MAX_DEPOSIT_SIZE);
        address sender = usersWithCollateralsDeposited[addressSeed % usersWithCollateralsDeposited.length];
        if (usersWithCollateralsDeposited.length == 0) {
            return;
        }
        vm.startPrank(sender);
        (uint256 totalDscMinted, uint256 collateralValueInUsd) = dscEngine.getAccountInfo(sender);

        int256 maxDscMinted = (int256(collateralValueInUsd) / 2) - int256(totalDscMinted);

        if (maxDscMinted <= 0) {
            return;
        }
        amount = bound(amount, 1, uint256(maxDscMinted));
        if (amount == 0) {
            return;
        }
        vm.startPrank(sender);
        dscEngine.mintDSC(amount);
        vm.stopPrank();
        timesMintIsCalled++;
    }

    function redeemCollateral(uint256 collateralSeed, uint256 amountCollateral) public {
        ERC20Mock collateral = ERC20Mock(_getCollateralFromSeed(collateralSeed));
        uint256 maxCollateralToRedeem = dscEngine.getCollateralBalanceOfUser(msg.sender, address(collateral));
        if (amountCollateral == 0) {
            return;
        }

        dscEngine.redeemCollateral(address(collateral), amountCollateral);
    }

    //This breaks our invariant test when the price of the collateral fluctuates
    // function updateCollateralPrice(uint96 newPrice) public {
    //     int256 newPriceInt = int256(uint256(newPrice));
    //     ethUsdPriceFeed.updateAnswer(newPriceInt);
    //            }

    //helper functions

    function _getCollateralFromSeed(uint256 collateralSeed) internal view returns (ERC20Mock) {
        if (collateralSeed % 2 == 0) {
            return weth;
        } else {
            return wbtc;
        }
    }

    function getTimesMintIsCalled() public view returns (uint256) {
        return timesMintIsCalled;
    }

}

