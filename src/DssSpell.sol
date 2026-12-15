// SPDX-FileCopyrightText: © 2020 Dai Foundation <www.daifoundation.org>
// SPDX-License-Identifier: AGPL-3.0-or-later
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU Affero General Public License as published by
// the Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU Affero General Public License for more details.
//
// You should have received a copy of the GNU Affero General Public License
// along with this program.  If not, see <https://www.gnu.org/licenses/>.

pragma solidity 0.8.16;

import { DssExec } from "dss-exec-lib/DssExec.sol";
import { DssAction, DssExecLib } from "dss-exec-lib/DssAction.sol";
import { GemAbstract } from "dss-interfaces/ERC/GemAbstract.sol";
import { JugAbstract } from "dss-interfaces/dss/JugAbstract.sol";
import { VatAbstract } from "dss-interfaces/dss/VatAbstract.sol";
// Copied from https://github.com/sky-ecosystem/endgame-toolkit/blob/4f238f9b23298190150d49482bad56c00f0af825/script/dependencies/treasury-funded-farms/TreasuryFundedFarmingInit.sol
import { TreasuryFundedFarmingInit, FarmingUpdateVestParams } from "./dependencies/endgame-toolkit/treasury-funded-farms/TreasuryFundedFarmingInit.sol";

interface AllocatorVaultLike {
    function ilk() external view returns (bytes32);
}

interface SkyLike {
    function burn(address from, uint256 value) external;
}

interface FarmOwnerLike {
    function setRewardsDuration(uint256 duration) external;
}

interface SubProxyLike {
    function exec(address target, bytes calldata args) external payable returns (bytes memory out);
}

interface SubProxyMethodsLike {
    function transfer(address token, address to, uint256 amount) external;
}

interface DssBlow2Like {
    function blow() external;
}

contract DssSpellAction is DssAction {
    // Provides a descriptive tag for bot consumption
    // This should be modified weekly to provide a summary of the actions
    // Hash: cast keccak -- "$(wget 'https://raw.githubusercontent.com/sky-ecosystem/executive-votes/e06812e2af15284c8103e7a91fd7c7f53aecc439/2026/executive-vote-2026-12-17-dssexeclib-msc-tmf.md' -q -O - 2>/dev/null)"
    string public constant override description = "2026-12-17 MakerDAO Executive Spell | Hash: 0x28698f65c775b7f7dfdd8b0e9d2bd6fc1776b0ee292758be40bdcc7e863aa7ca";

    // Set office hours according to the summary
    function officeHours() public pure override returns (bool) {
        return true;
    }

    // ---------- Rates ----------
    // Many of the settings that change weekly rely on the rate accumulator
    // described at https://docs.makerdao.com/smart-contract-modules/rates-module
    // To check this yourself, use the following rate calculation (example 8%):
    //
    // $ bc -l <<< 'scale=27; e( l(1.08)/(60 * 60 * 24 * 365) )'
    //
    // A table of rates can be found at
    //    https://ipfs.io/ipfs/QmVp4mhhbwWGTfbh2BzwQB9eiBrQBKiqcPRZCaAxNUaar6
    //
    // uint256 internal constant X_PCT_RATE = ;

    // ---------- Math ----------
    uint256 internal constant WAD = 10 ** 18;
    uint256 internal constant RAY = 10 ** 27;

    // ---------- Contracts ----------
    address internal immutable MCD_VAT                  = DssExecLib.vat();
    address internal immutable MCD_JUG                  = DssExecLib.jug();
    address internal immutable MCD_VOW                  = DssExecLib.vow();
    address internal immutable SKY                      = DssExecLib.sky();
    address internal immutable USDS                     = DssExecLib.usds();
    address internal immutable ALLOCATOR_SPARK_A_VAULT  = DssExecLib.getChangelogAddress("ALLOCATOR_SPARK_A_VAULT");
    address internal immutable SPARK_SUBPROXY           = DssExecLib.getChangelogAddress("SPARK_SUBPROXY");
    address internal immutable ALLOCATOR_BLOOM_A_VAULT  = DssExecLib.getChangelogAddress("ALLOCATOR_BLOOM_A_VAULT");
    address internal immutable GROVE_SUBPROXY           = DssExecLib.getChangelogAddress("GROVE_SUBPROXY");
    address internal immutable ALLOCATOR_OBEX_A_VAULT   = DssExecLib.getChangelogAddress("ALLOCATOR_OBEX_A_VAULT");
    address internal immutable OBEX_SUBPROXY            = DssExecLib.getChangelogAddress("OBEX_SUBPROXY");
    address internal immutable SKYBASE_SUBPROXY         = DssExecLib.getChangelogAddress("SKYBASE_SUBPROXY");
    address internal immutable ALLOCATOR_PRYSM_A_VAULT  = DssExecLib.getChangelogAddress("ALLOCATOR_PRYSM_A_VAULT");
    address internal immutable OSERO_SUBPROXY           = DssExecLib.getChangelogAddress("OSERO_SUBPROXY");
    address internal immutable REWARDS_DIST_LSSKY_SKY   = DssExecLib.getChangelogAddress("REWARDS_DIST_LSSKY_SKY");
    address internal immutable MCD_SPLIT                = DssExecLib.getChangelogAddress("MCD_SPLIT");
    address internal immutable REWARDS_OWNER_LSSKY_USDS = DssExecLib.getChangelogAddress("REWARDS_OWNER_LSSKY_USDS");
    address internal immutable SUBPROXY_METHODS         = DssExecLib.getChangelogAddress("SUBPROXY_METHODS");
    address internal immutable CCEA1_SUBPROXY           = DssExecLib.getChangelogAddress("CCEA1_SUBPROXY");
    address internal immutable AMATSU_SUBPROXY          = DssExecLib.getChangelogAddress("AMATSU_SUBPROXY");
    address internal immutable OZONE_SUBPROXY           = DssExecLib.getChangelogAddress("OZONE_SUBPROXY");
    address internal immutable KEEL_SUBPROXY            = DssExecLib.getChangelogAddress("KEEL_SUBPROXY");
    address internal immutable MCD_BLOW2                = DssExecLib.getChangelogAddress("MCD_BLOW2");
    address internal immutable STUSDS_RATE_SETTER       = DssExecLib.getChangelogAddress("STUSDS_RATE_SETTER");
    address internal immutable SAFE_HARBOR_AGREEMENT    = DssExecLib.getChangelogAddress("SAFE_HARBOR_AGREEMENT");
    address internal immutable SPARK_STARGUARD          = DssExecLib.getChangelogAddress("SPARK_STARGUARD");
    address internal immutable GROVE_STARGUARD          = DssExecLib.getChangelogAddress("GROVE_STARGUARD");

    // ---------- Wallets ----------
    address internal constant CORE_COUNCIL_BUDGET_MULTISIG = 0x210CFcF53d1f9648C1c4dcaEE677f0Cb06914364;

    // ---------- Spark Spell ----------
    address internal constant SPARK_SPELL      = 0x105D08cd93F31eCeC6F60B22D37EF9b56125307f;
    bytes32 internal constant SPARK_SPELL_HASH = 0xb3645c8042b4c4e6545ea26b43e23f3c05e288cc25f33b71d18268d076c8c4cd;

    // ---------- Grove Spell ----------
    address internal constant GROVE_SPELL      = 0x8Ed8e56E73B456728FAD04D8DeC67cB83A1C0102;
    bytes32 internal constant GROVE_SPELL_HASH = 0xdeebd27cb11c74101b8ec441ba1f6aeaa7205171f582a6e489f2195953e7cd91;

    function actions() public override {
        // ---------- Upgrade DssExecLib ----------
        // Forum: https://forum.skyeco.com/t/technical-scope-of-the-dssexeclib-v0-1-0-upgrade/28428
        // Forum: https://forum.skyeco.com/t/technical-scope-of-the-dssexeclib-v0-1-0-upgrade/28428/5

        // Upgrade the DssExecLib to v0.1.0 at 0x99933a7b2982Ea2ad3d7e9027Cd034197aA562C2
        // Note: The library upgrade itself requires no on-chain action and the configuration update required for the library upgrade was done in a separate PR (spells-mainnet #579).

        // Call DssExecLib.delegateVat(DssExecLib.usdsJoin())
        DssExecLib.delegateVat(DssExecLib.usdsJoin());

        // ---------- Monthly Settlement Cycle for November ----------
        // Forum: https://forum.skyeco.com/t/msc-15-settlement-summary-november-2026/28596
        // Atlas: https://sky-atlas.io/#6f8d5065-d6ff-4add-9a28-eadeffa7ed1a

        // Mint 11,301,039 USDS debt in ALLOCATOR-SPARK-A and transfer the amount to the surplus buffer.
        _takeAllocatorPayment(ALLOCATOR_SPARK_A_VAULT, 11_301_039 * WAD);

        // Send 2,042,585 USDS from the surplus buffer to the SPARK_SUBPROXY
        DssExecLib.sendPaymentFromSurplusBuffer(DssExecLib.usdsJoin(), SPARK_SUBPROXY, 2_042_585);

        // Mint 6,611,941 USDS debt in ALLOCATOR-BLOOM-A and transfer the amount to the surplus buffer.
        _takeAllocatorPayment(ALLOCATOR_BLOOM_A_VAULT, 6_611_941 * WAD);

        // Send 2,024,753 USDS from the surplus buffer to the GROVE_SUBPROXY
        DssExecLib.sendPaymentFromSurplusBuffer(DssExecLib.usdsJoin(), GROVE_SUBPROXY, 2_024_753);

        // Mint 1,446,925 USDS debt in ALLOCATOR-OBEX-A and transfer the amount to the surplus buffer.
        _takeAllocatorPayment(ALLOCATOR_OBEX_A_VAULT, 1_446_925 * WAD);

        // Send 423,662 USDS from the surplus buffer to the OBEX_SUBPROXY
        DssExecLib.sendPaymentFromSurplusBuffer(DssExecLib.usdsJoin(), OBEX_SUBPROXY, 423_662);

        // Send 127,474 USDS from the surplus buffer to the SKYBASE_SUBPROXY
        DssExecLib.sendPaymentFromSurplusBuffer(DssExecLib.usdsJoin(), SKYBASE_SUBPROXY, 127_474);

        // Mint 50,689 USDS debt in ALLOCATOR-PRYSM-A and transfer the amount to the surplus buffer.
        _takeAllocatorPayment(ALLOCATOR_PRYSM_A_VAULT, 50_689 * WAD);

        // Send 35,295 USDS from the surplus buffer to the OSERO_SUBPROXY
        DssExecLib.sendPaymentFromSurplusBuffer(DssExecLib.usdsJoin(), OSERO_SUBPROXY, 35_295);

        // ---------- Treasury Management Function ----------
        // Forum: https://forum.skyeco.com/t/treasury-management-function-tmf-configurations/28153/13
        // Atlas: https://sky-atlas.io/#f67a5780-11d5-4014-8254-795080c77133

        // Send 4,055,326 USDS from the surplus buffer to the Core Council Buffer (0x210CFcF53d1f9648C1c4dcaEE677f0Cb06914364)
        DssExecLib.sendPaymentFromSurplusBuffer(DssExecLib.usdsJoin(), CORE_COUNCIL_BUDGET_MULTISIG, 4_055_326);

        // Burn 134,890,680 SKY tokens from the PauseProxy Balance
        SkyLike(SKY).burn(address(this), 134_890_680 * WAD);

        // Update LSSKY->SKY Farm vest by calling `TreasuryFundedFarmingInit.updateFarmVest()` with params:
        TreasuryFundedFarmingInit.updateFarmVest(FarmingUpdateVestParams({
            // dist: 0x675671A8756dDb69F7254AFB030865388Ef699Ee
            dist: REWARDS_DIST_LSSKY_SKY,
            // vestTot: 146,313,119 SKY
            vestTot: 146_313_119 * WAD,
            // vestBgn: block.timestamp
            vestBgn: block.timestamp,
            // vestTau: 90 days
            vestTau: 90 days
        }));

        // Decrease splitter.hop by 175 seconds from 2,119 seconds to 1,944 seconds
        DssExecLib.setValue(MCD_SPLIT, "hop", 1_944);

        // Decrease rewardsDuration in REWARDS_LSSKY_USDS by 175 seconds from 2,119 seconds to 1,944 seconds
        // Note: REWARDS_LSSKY_USDS ownership was transferred to REWARDS_OWNER_LSSKY_USDS in the 2026-08-13 spell, so this has to be routed through the FarmOwner
        FarmOwnerLike(REWARDS_OWNER_LSSKY_USDS).setRewardsDuration(1_944);

        // ---------- Transfer Non-Allocating Agent Genesis Capital to the Surplus Buffer ----------
        // Forum: https://forum.skyeco.com/t/atlas-edit-weekly-cycle-proposal-week-of-2026-12-14/28602
        // Poll: https://vote.sky.money/polling/QmXWrfz5

        // Execute SUBPROXY_METHODS in CCEA1_SUBPROXY to transfer entire USDS balance to MCD_BLOW2
        SubProxyLike(CCEA1_SUBPROXY).exec(
            SUBPROXY_METHODS,
            abi.encodeWithSelector(
                SubProxyMethodsLike.transfer.selector, USDS, MCD_BLOW2, GemAbstract(USDS).balanceOf(CCEA1_SUBPROXY)
            )
        );

        // Execute SUBPROXY_METHODS in AMATSU_SUBPROXY to transfer entire USDS balance to MCD_BLOW2
        SubProxyLike(AMATSU_SUBPROXY).exec(
            SUBPROXY_METHODS,
            abi.encodeWithSelector(
                SubProxyMethodsLike.transfer.selector, USDS, MCD_BLOW2, GemAbstract(USDS).balanceOf(AMATSU_SUBPROXY)
            )
        );

        // Execute SUBPROXY_METHODS in OZONE_SUBPROXY to transfer entire USDS balance to MCD_BLOW2
        SubProxyLike(OZONE_SUBPROXY).exec(
            SUBPROXY_METHODS,
            abi.encodeWithSelector(
                SubProxyMethodsLike.transfer.selector, USDS, MCD_BLOW2, GemAbstract(USDS).balanceOf(OZONE_SUBPROXY)
            )
        );

        // Execute SUBPROXY_METHODS in KEEL_SUBPROXY to transfer entire USDS balance to MCD_BLOW2
        SubProxyLike(KEEL_SUBPROXY).exec(
            SUBPROXY_METHODS,
            abi.encodeWithSelector(
                SubProxyMethodsLike.transfer.selector, USDS, MCD_BLOW2, GemAbstract(USDS).balanceOf(KEEL_SUBPROXY)
            )
        );

        // Call blow on MCD_BLOW2 to add all funds to the surplus buffer
        DssBlow2Like(MCD_BLOW2).blow();

        // ---------- stUSDS BEAM Parameter Updates ----------
        // Forum: https://forum.skyeco.com/t/stusds-beam-rate-setter-configuration/27161/101
        // Poll: https://vote.sky.money/polling/QmcDY2uP

        // Reduce STUSDS_RATE_SETTER tau by 43,200 seconds, from 57,600 seconds (16 hours) to 14,400 seconds (4 hours)
        DssExecLib.setValue(STUSDS_RATE_SETTER, "tau", 4 hours);

        // Increase STUSDS_RATE_SETTER stepStrBps by 2,000 basis points, from 500 bps to 2,500 bps
        DssExecLib.setValue(STUSDS_RATE_SETTER, "STR", "step", 2_500);

        // Increase STUSDS_RATE_SETTER stepDutyBps by 2,000 basis points, from 500 bps to 2,500 bps
        DssExecLib.setValue(STUSDS_RATE_SETTER, "LSEV2-SKY-A", "step", 2_500);

        // All other stUSDS-BEAM parameters (minStrBps, minDutyBps, maxStrBps, maxDutyBps, maxCap and maxLine) remain unchanged.
        // Note: No action required.

        // ---------- Update SafeHarbor Agreement ----------
        // Atlas: https://sky-atlas.io/#fcd868db-4a91-4ee0-baf5-1ebd40fc651e

        // Note: code below is generated via Safe Harbor script, thus the formatting may be different than the usual spell instructions format
        bytes[] memory calldatas = new bytes[](1);

        // Add accounts to eip155:1 chain: 0x99933a7b2982Ea2ad3d7e9027Cd034197aA562C2 (scope=0)
        calldatas[0] = hex'46c2b7340000000000000000000000000000000000000000000000000000000000000040000000000000000000000000000000000000000000000000000000000000008000000000000000000000000000000000000000000000000000000000000000086569703135353a310000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000001000000000000000000000000000000000000000000000000000000000000002000000000000000000000000000000000000000000000000000000000000000400000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000002a30783939393333613762323938324561326164336437653930323743643033343139376141353632433200000000000000000000000000000000000000000000';

        _updateSafeHarbor(calldatas);

        // ---------- Spark Proxy Spell ----------
        // Forum: https://forum.skyeco.com/t/december-17-2026-proposed-changes-to-spark-for-upcoming-spell/28579
        // Poll: https://snapshot.org/#/s:sparkfi.eth/proposal/0x7e407135aaa052e3dfcc7118c2143e8b3213d7a3573f771fe25ff0a2f440ef2d
        // Poll: https://snapshot.org/#/s:sparkfi.eth/proposal/0x285a8884fc97fa298a737d9accad994251e755022cbf314a0668290a625ea99e
        // Poll: https://snapshot.org/#/s:sparkfi.eth/proposal/0xc848da9724b9d9b50d45c19b4318a7ae3d93df11d98582a01816c1e941d4d110
        // Poll: https://snapshot.org/#/s:sparkfi.eth/proposal/0x6cad20c4cc1a8fe87ed4515129b95052f6e182769ce7a7d1319d03ff24944d96
        // Poll: https://snapshot.org/#/s:sparkfi.eth/proposal/0x085d490f49773f84aea89b20e8842670989b6e8a47abc7a4ec1054c860b46b78
        // Poll: https://snapshot.org/#/s:sparkfi.eth/proposal/0xd06c7059144dce1581c88d825c25c31f27f3f797885014eee10fa85e7330b36e
        // Atlas: https://sky-atlas.io/#6029a425-ad81-46c5-866d-94e2ff663873
        // Atlas: https://sky-atlas.io/#ea73f176-0b94-4e93-b1ee-ca498ac5a6c6
        // Poll: https://vote.sky.money/polling/QmdVBgE4
        // Poll: https://snapshot.org/#/s:sparkfi.eth/proposal/0xf3ab62d405c6dd910e89f6b30d8c863ca2a3974d0c6b44326a4e1992a47a34f7

        // Whitelist Spark spell with address 0x105D08cd93F31eCeC6F60B22D37EF9b56125307f and codehash 0xb3645c8042b4c4e6545ea26b43e23f3c05e288cc25f33b71d18268d076c8c4cd in SPARK_STARGUARD, direct execution: No
        DssExecLib.plotStarSpell(SPARK_STARGUARD, SPARK_SPELL, SPARK_SPELL_HASH);

        // ---------- Grove Proxy Spell ----------
        // Forum: https://forum.skyeco.com/t/december-17-2026-proposed-changes-to-grove-for-upcoming-spell/28566
        // Poll: https://vote.sky.money/polling/QmdVBgE4
        // Poll: https://snapshot.box/#/s:grovefinance.eth/proposal/0xfb9492d24b4af075640e4ae8a19208f57287bfd4b908e0c86bc9d2bc5c132f81

        // Whitelist Grove spell with address 0x8Ed8e56E73B456728FAD04D8DeC67cB83A1C0102 and codehash 0xdeebd27cb11c74101b8ec441ba1f6aeaa7205171f582a6e489f2195953e7cd91 in GROVE_STARGUARD, direct execution: No
        DssExecLib.plotStarSpell(GROVE_STARGUARD, GROVE_SPELL, GROVE_SPELL_HASH);
    }

    // ---------- Helper Functions ----------

    /// @notice Wraps the operations required to take a payment from a Prime agent
    /// @dev This function effectively increases the debt of the associated Allocator Vault,
    ///      regardless if there is enough room in its debt ceiling.
    /// @param vault The address of the allocator vault
    /// @param wad The amount in wad precision (10 ** 18)
    function _takeAllocatorPayment(address vault, uint256 wad) internal {
        require(wad > 0, "takeAllocatorPayment/zero-amount");
        bytes32 ilk = AllocatorVaultLike(vault).ilk();
        uint256 rate = JugAbstract(MCD_JUG).drip(ilk);
        require(rate > 0, "takeAllocatorPayment/jug-ilk-not-initialized");
        // Note: divup - rounds up in favor of Core.
        uint256 dart = ((wad * RAY - 1) / rate) + 1;
        require(dart <= uint256(type(int256).max), "takeAllocatorPayment/dart-too-large");
        // Note: Take the amount needed, but keep it in the Vow.
        //       This basically generates both sin[vow] and dai[vow] at the same time.
        VatAbstract(MCD_VAT).suck(MCD_VOW, MCD_VOW, dart * rate);
        // Note: Increase the outstanding debt of the vault, while reducing sin[vow], canceling out the sin generated by vat.suck.
        //       The net effect is that dai[vow] and urn[vault].art increase.
        VatAbstract(MCD_VAT).grab(ilk, vault, address(0), MCD_VOW, 0, int256(dart));
    }

    /// @notice Wraps the operations required to update the Safe Harbor agreement.
    /// @dev This function executes pre-encoded function calls on the Safe Harbor agreement contract.
    ///      The calldatas array contains ABI-encoded function calls (selector + parameters) that
    ///      will be executed sequentially on the Safe Harbor agreement contract.
    /// @param calldatas Array of ABI-encoded function calls to execute on the Safe Harbor agreement contract
    function _updateSafeHarbor(bytes[] memory calldatas) internal {
        for (uint256 i = 0; i < calldatas.length; i++) {
            (bool success,) = SAFE_HARBOR_AGREEMENT.call(calldatas[i]);
            require(success, "updateSafeHarbor/safe-harbor-update-failed");
        }
    }
}

contract DssSpell is DssExec {
    constructor() DssExec(block.timestamp + 30 days, address(new DssSpellAction())) {}
}
