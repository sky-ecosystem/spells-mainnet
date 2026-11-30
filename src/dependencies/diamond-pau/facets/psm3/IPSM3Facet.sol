// SPDX-License-Identifier: AGPL-3.0-or-later
pragma solidity 0.8.16;

import { IFacet } from "../IFacet.sol";

/**
 * @title  IPSM3Facet
 * @notice PAU facet for depositing into and withdrawing from the Spark PSM3 (multi-asset Peg
 *         Stability Module).
 */
interface IPSM3Facet is IFacet {

    /**********************************************************************************************/
    /*** Events                                                                                 ***/
    /**********************************************************************************************/

    /**
     * @notice Emitted when an asset is deposited into the PSM.
     * @param  asset  Address of the deposited asset token.
     * @param  amount Amount of asset deposited (native token decimals).
     * @param  shares Amount of PSM shares received.
     */
    event PSM3Deposit(address indexed asset, uint256 amount, uint256 shares);

    /**
     * @notice Emitted when an asset is withdrawn from the PSM.
     * @param  asset           Address of the withdrawn asset token.
     * @param  assetsWithdrawn Actual amount of asset withdrawn (native decimals).
     * @param  sharesBurned    Amount of PSM shares burned.
     */
    event PSM3Withdraw(address indexed asset, uint256 assetsWithdrawn, uint256 sharesBurned);

    /**********************************************************************************************/
    /*** Interactive Functions                                                                  ***/
    /**********************************************************************************************/

    /**
     * @notice Deposits an asset into the PSM.
     * @param  asset  Address of the asset to deposit.
     * @param  amount Amount of asset to deposit (native token decimals).
     * @return shares Amount of PSM shares received.
     */
    function deposit(address asset, uint256 amount) external returns (uint256 shares);

    /**
     * @notice Withdraws an asset from the PSM up to `maxAmount`.
     * @param  asset           Address of the asset to withdraw.
     * @param  maxAmount       Maximum amount of asset to withdraw (native decimals).
     * @return assetsWithdrawn Actual amount of asset withdrawn.
     */
    function withdraw(address asset, uint256 maxAmount) external returns (uint256 assetsWithdrawn);

    /**********************************************************************************************/
    /*** Variables                                                                              ***/
    /**********************************************************************************************/

    /// @notice Address of the PSM3 contract (immutable).
    function psm() external view returns (address);

    /**********************************************************************************************/
    /*** View/Pure Functions                                                                    ***/
    /**********************************************************************************************/

    /**
     * @notice Returns the derived deposit rate limit key for a PSM3 asset.
     * @param  asset Address of the asset.
     * @return key   Derived rate limit key.
     */
    function getDepositRateLimitKey(address asset) external pure returns (bytes32 key);

    /**
     * @notice Returns the derived withdraw rate limit key for a PSM3 asset.
     * @param  asset Address of the asset.
     * @return key   Derived rate limit key.
     */
    function getWithdrawRateLimitKey(address asset) external pure returns (bytes32 key);

}
