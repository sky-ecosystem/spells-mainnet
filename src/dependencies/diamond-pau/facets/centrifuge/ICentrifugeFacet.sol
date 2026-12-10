// SPDX-License-Identifier: AGPL-3.0-or-later
pragma solidity 0.8.16;

import { IFacet } from "../IFacet.sol";

/**
 * @title  ICentrifugeFacet
 * @notice PAU facet for interacting with Centrifuge V3 vaults. Supports cancel, claim-cancel,
 *         and cross-chain share transfers via Centrifuge spokes.
 */
interface ICentrifugeFacet is IFacet {

    /**********************************************************************************************/
    /*** Events                                                                                 ***/
    /**********************************************************************************************/

    /**
     * @notice Emitted when a pending deposit request is cancelled.
     * @param  token Address of the Centrifuge vault token.
     */
    event CentrifugeCancelDepositRequest(address indexed token);

    /**
     * @notice Emitted when a pending redeem request is cancelled.
     * @param  token Address of the Centrifuge vault token.
     */
    event CentrifugeCancelRedeemRequest(address indexed token);

    /**
     * @notice Emitted when assets from a cancelled deposit request are claimed.
     * @param  token  Address of the Centrifuge vault token.
     * @param  assets Amount of assets claimed.
     */
    event CentrifugeClaimCancelDepositRequest(address indexed token, uint256 assets);

    /**
     * @notice Emitted when shares from a cancelled redeem request are claimed.
     * @param  token  Address of the Centrifuge vault token.
     * @param  shares Amount of shares claimed.
     */
    event CentrifugeClaimCancelRedeemRequest(address indexed token, uint256 shares);

    /**
     * @notice Emitted when a cross-chain recipient is configured for a centrifuge ID.
     * @param  centrifugeId Centrifuge chain identifier for the destination.
     * @param  recipient    Bytes32-encoded recipient address on the destination chain.
     */
    event CentrifugeRecipientSet(uint16 indexed centrifugeId, bytes32 indexed recipient);

    /**
     * @notice Emitted when vault shares are transferred cross-chain.
     * @param  token        Address of the Centrifuge vault token.
     * @param  amount       Amount of shares transferred.
     * @param  centrifugeId Centrifuge chain identifier for the destination.
     */
    event CentrifugeTransferShares(
        address indexed token,
        uint128         amount,
        uint16  indexed centrifugeId
    );

    /**********************************************************************************************/
    /*** Interactive Functions                                                                  ***/
    /**********************************************************************************************/

    /**
     * @notice Cancels a pending deposit request on a Centrifuge vault.
     * @param  token Address of the Centrifuge vault token.
     */
    function cancelDepositRequest(address token) external;

    /**
     * @notice Cancels a pending redeem request on a Centrifuge vault.
     * @param  token Address of the Centrifuge vault token.
     */
    function cancelRedeemRequest(address token) external;

    /**
     * @notice Claims assets returned from a cancelled deposit request.
     * @param  token Address of the Centrifuge vault token.
     */
    function claimCancelDepositRequest(address token) external;

    /**
     * @notice Claims shares returned from a cancelled redeem request.
     * @param  token Address of the Centrifuge vault token.
     */
    function claimCancelRedeemRequest(address token) external;

    /**
     * @notice Sets the cross-chain recipient for a given centrifuge chain ID.
     * @param  centrifugeId Centrifuge chain identifier.
     * @param  recipient    Bytes32-encoded recipient address.
     */
    function setRecipient(uint16 centrifugeId, bytes32 recipient) external;

    /**
     * @notice Transfers vault shares cross-chain via the Centrifuge spoke.
     * @notice Requires ETH for cross-chain messaging fees (payable).
     * @param  token        Address of the Centrifuge vault token.
     * @param  amount       Amount of shares to transfer.
     * @param  centrifugeId Centrifuge chain identifier for the destination.
     */
    function transferShares(address token, uint128 amount, uint16 centrifugeId) external payable;

    /**********************************************************************************************/
    /*** Variables                                                                              ***/
    /**********************************************************************************************/

    /// @notice Centrifuge V3 vault requests are non-fungible and use a fixed request ID of 0.
    function REQUEST_ID() external pure returns (uint256);

    /**********************************************************************************************/
    /*** View/Pure Functions                                                                    ***/
    /**********************************************************************************************/

    /**
     * @notice Returns the configured recipient for a centrifuge chain ID.
     * @param  centrifugeId Centrifuge chain identifier.
     * @return recipient    Bytes32-encoded recipient. Zero if not set.
     */
    function getRecipient(uint16 centrifugeId) external view returns (bytes32 recipient);

    /**
     * @notice Returns the derived cancel deposit rate limit key for a vault token.
     * @param  token Address of the Centrifuge vault token.
     * @return key   Derived rate limit key.
     */
    function getCancelDepositRateLimitKey(address token) external pure returns (bytes32 key);

    /**
     * @notice Returns the derived claim cancel deposit rate limit key for a vault token.
     * @param  token Address of the Centrifuge vault token.
     * @return key   Derived rate limit key.
     */
    function getClaimCancelDepositRateLimitKey(address token) external pure returns (bytes32 key);

    /**
     * @notice Returns the derived cancel redeem rate limit key for a vault token.
     * @param  token Address of the Centrifuge vault token.
     * @return key   Derived rate limit key.
     */
    function getCancelRedeemRateLimitKey(address token) external pure returns (bytes32 key);

    /**
     * @notice Returns the derived claim cancel redeem rate limit key for a vault token.
     * @param  token Address of the Centrifuge vault token.
     * @return key   Derived rate limit key.
     */
    function getClaimCancelRedeemRateLimitKey(address token) external pure returns (bytes32 key);

    /**
     * @notice Returns the derived cross-chain transfer rate limit key.
     * @param  token        Address of the Centrifuge vault token.
     * @param  centrifugeId Centrifuge chain identifier for the destination.
     * @param  spoke        Address of the spoke contract.
     * @return key          Derived rate limit key.
     */
    function getTransferRateLimitKey(address token, uint16 centrifugeId, address spoke)
        external
        pure
        returns (bytes32 key);

}
