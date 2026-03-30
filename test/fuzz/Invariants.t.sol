//what are our invariants? Properties that should always hold true, no matter what sequence of transactions are executed on the contract.
// 1. The total supply of DSC should always be less than or equal to the total value of collateral locked in the system. This ensures that the system is always overcollateralized and can cover all outstanding debt.
// 2. Getter view functions should not revert. This ensures that users can always query the state of the contract without encountering errors, which is crucial for a good user experience and for the functioning of other contracts that may interact with our contract.

// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test, console} from "forge-std/Test.sol";
import {StdInvariant} from "forge-std/StdInvariant.sol";
import {DeployDSC} from "../../script/DeployDSC.s.sol";
import {DSCEngine} from "../../src/DSCEngine.sol";
import {DecentralizedStableCoin} from "../../src/DecentralizedStableCoin.sol";
import {HelperConfig} from "../../script/HelperConfig.s.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {Handler} from "./Handler.t.sol";

contract Invariants is StdInvariant, Test {
    DeployDSC deployer;
    DSCEngine dscEngine;
    DecentralizedStableCoin dsc;
    HelperConfig helperConfig;
    address weth;
    address wbtc;
    Handler handler;

    function setUp() external {
        deployer = new DeployDSC();
        (dsc, dscEngine, helperConfig) = deployer.run();
        (,, weth, wbtc,) = helperConfig.activeNetworkConfig();
        handler = new Handler(dscEngine, dsc);
        targetContract(address(handler));
    }

    function invariant_protocolMustHaveMoreValueThanTotalSupply() public view {
        uint256 totalSupply = dsc.totalSupply();
        uint256 totalWethDeposited = IERC20(weth).balanceOf(address(dscEngine));
        uint256 totalWbtcDeposited = IERC20(wbtc).balanceOf(address(dscEngine));
        uint256 wethValue = dscEngine.getUsdValue(weth, totalWethDeposited);
        uint256 wbtcValue = dscEngine.getUsdValue(wbtc, totalWbtcDeposited);

        console.log("total WETH deposited: ", totalWethDeposited);
        console.log("total WBTC deposited: ", totalWbtcDeposited);
        console.log("weth value: ", wethValue);
        console.log("wbtc value: ", wbtcValue);
        console.log("total supply: ", totalSupply);
        console.log("times mint is called: ", handler.timesMintIsCalled());

        assert(wethValue + wbtcValue >= totalSupply);
    }

    // Invariant 2: Getter view functions should not revert.
    function invariant_getterFunctionsDoNotRevert() public view {
        // Here we would call various getter functions from our contract to ensure they do not revert.
        // For example:
        // dsc.getCollateralizationRatio();
        // dsc.getUserCollateralBalance(user);
        // dsc.getUserDebtBalance(user);
    }
}
