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
import { DssAutoLineAbstract } from "dss-interfaces/dss/DssAutoLineAbstract.sol";
// Note: The dependency was copied from https://github.com/sky-ecosystem/diamond-pau/tree/b0b7efd0d56f83b4543381750283fb77c718d3e5 (OpenZeppelin interfaces from its lib/openzeppelin-contracts submodule at dbb6104ce834628e473d2173bbc9d47f81a9eec3)
// Note: The solc version in the copied dependency is set to 0.8.16 to match the rest of the project and the import was updated to the local path within the project.
import { BeaconConfig } from "./dependencies/diamond-pau/libraries/BeaconConfig.sol";

interface StarGuardLike {
    function plot(address addr_, bytes32 tag_) external;
}

contract DssSpellAction is DssAction {
    // Provides a descriptive tag for bot consumption
    // This should be modified weekly to provide a summary of the actions
    // Hash: cast keccak -- "$(wget 'TODO' -q -O - 2>/dev/null)"
    string public constant override description = "2026-12-03 MakerDAO Executive Spell | Hash: TODO";

    // Set office hours according to the summary
    function officeHours() public pure override returns (bool) {
        return true;
    }

    // Note: by the previous convention it should be a comma-separated list of DAO resolutions IPFS hashes
    string public constant dao_resolutions = "bafkreidxmwchm5ri7obcsjnvtppr5ghhbi6e5p7nxmxjfdn6kkk7xjivgy,bafkreianvb4nd5wohxnhfu23fhnrrekgoozcexvkkdac25pazc27o2ugpe";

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
    uint256 internal constant MILLION = 10 ** 6;
    uint256 internal constant WAD     = 10 ** 18;

    // ---------- Contracts ----------
    address internal immutable MCD_IAM_AUTO_LINE = DssExecLib.autoLine();
    address internal immutable MKR_SKY           = DssExecLib.getChangelogAddress("MKR_SKY");
    address internal immutable PAU_BEACON        = DssExecLib.getChangelogAddress("PAU_BEACON");
    address internal immutable OSERO_STARGUARD   = DssExecLib.getChangelogAddress("OSERO_STARGUARD");

    address internal constant NFAT_PRIME_FACET = 0x74d139d6e730F29D62F2Acc6A3b59dF2f2d6D9A8;
    address internal constant NFAT_HALO_FACET  = 0xFB0b4Ff6507d57a0ac7BD10b53C1F2De827F87C1;
    address internal constant SWAP_ASSET_FACET = 0x68A6f3b1d189d00A226A8C710B45a4bb93A74B79;

    // ---------- Osero Spell ----------
    address internal constant OSERO_SPELL      = 0x23746C0C71a05428a59f4EF05dd45671E1f46d06;
    bytes32 internal constant OSERO_SPELL_HASH = 0x343a3665092e8d32e9b73a7bd1b5f497c7547c4adc6f77152f09ae1129cb304b;

    function actions() public override {
        // ---------- Increase DC-IAM Parameters for Osero ----------
        // Forum: https://forum.skyeco.com/t/december-3-2026-proposed-changes-to-osero-for-upcoming-spell/28433
        // Atlas: https://sky-atlas.io/#41a1ae38-4f5c-468f-b6ba-47e16ecc5aec

        DssExecLib.setIlkAutoLineParameters({
            _ilk: "ALLOCATOR-PRYSM-A",
            // Increase ALLOCATOR-PRYSM-A's maximum debt ceiling from 100 million to 500 million USDS
            _amount: 500 * MILLION,
            // Increase ALLOCATOR-PRYSM-A's target available debt from 15 million to 150 million USDS
            _gap: 150 * MILLION,
            // Leave ALLOCATOR-PRYSM-A's ttl unchanged at 24 hours
            _ttl: 24 hours
        });

        // Note: Apply the updated ALLOCATOR-PRYSM-A AutoLine configuration immediately
        DssAutoLineAbstract(MCD_IAM_AUTO_LINE).exec("ALLOCATOR-PRYSM-A");

        // ---------- Increase the MKR-SKY Delayed Upgrade Penalty ----------
        // Forum: https://forum.skyeco.com/t/delayed-migration-penalty-update-december-3rd-spell/28537
        // Atlas: https://sky-atlas.io/#ec820ddb-5d12-43d8-81b7-a7602a70332a

        // Increase the Delayed Upgrade Penalty for MKR-SKY conversions by 1 percentage point from 5% to 6%
        DssExecLib.setValue(MKR_SKY, "fee", 6 * WAD / 100);

        // ---------- Set WBTC Liquidation Incentives to 0 ----------
        // Forum: https://forum.skyeco.com/t/december-3-2026-wbtc-a-wbtc-b-wbtc-c-kick-incentive-changes/28503
        // Poll: TODO

        // Decrease WBTC-A Flat Kick Incentive (tip) by 250 DAI, from 250 DAI to 0 DAI.
        DssExecLib.setKeeperIncentiveFlatRate("WBTC-A", 0);

        // Decrease WBTC-A Proportional Kick Incentive (chip) by 0.10 percentage points, from 0.10% to 0%.
        DssExecLib.setKeeperIncentivePercent("WBTC-A", 0);

        // Decrease WBTC-B Flat Kick Incentive (tip) by 250 DAI, from 250 DAI to 0 DAI.
        DssExecLib.setKeeperIncentiveFlatRate("WBTC-B", 0);

        // Decrease WBTC-B Proportional Kick Incentive (chip) by 0.10 percentage points, from 0.10% to 0%.
        DssExecLib.setKeeperIncentivePercent("WBTC-B", 0);

        // Decrease WBTC-C Flat Kick Incentive (tip) by 250 DAI, from 250 DAI to 0 DAI.
        DssExecLib.setKeeperIncentiveFlatRate("WBTC-C", 0);

        // Decrease WBTC-C Proportional Kick Incentive (chip) by 0.10 percentage points, from 0.10% to 0%.
        DssExecLib.setKeeperIncentivePercent("WBTC-C", 0);

        // ---------- Whitelist NFATPrimeFacet, NFATHaloFacet, and SwapAssetFacet on Sky Beacon ----------
        // Forum: https://forum.skyeco.com/t/technical-scope-for-whitelisting-new-nfat-facets/28516
        // Poll: https://vote.sky.money/polling/QmcSj3Aa

        // Whitelist NFAT Facets on the Ethereum DPAU Beacon
        // Note: This is subtitle and the actions are following below

        // Call BeaconConfig.setNFATPrimeIntegration with the following arguments:
        BeaconConfig.setNFATPrimeIntegration({
            // beacon: PAU_BEACON (0x829dC2b7E94B1954F0764E573f2E0d45Afa28199)
            beacon: PAU_BEACON,
            // facet: NFAT_PRIME_FACET (0x74d139d6e730F29D62F2Acc6A3b59dF2f2d6D9A8)
            facet:  NFAT_PRIME_FACET
        });

        // Call BeaconConfig.setNFATHaloIntegration with the following arguments:
        BeaconConfig.setNFATHaloIntegration({
            // beacon: PAU_BEACON (0x829dC2b7E94B1954F0764E573f2E0d45Afa28199)
            beacon: PAU_BEACON,
            // facet: NFAT_HALO_FACET (0xFB0b4Ff6507d57a0ac7BD10b53C1F2De827F87C1)
            facet:  NFAT_HALO_FACET
        });

        // TODO: The action is not yet added in the executive sheet
        // Whitelist SwapAssetFacet on the Ethereum DPAU Beacon
        // Note: This is subtitle and the actions are following below

        // BeaconConfig.setSwapAssetIntegration with the following arguments:
         BeaconConfig.setSwapAssetIntegration({
            // beacon: PAU_BEACON (0x829dC2b7E94B1954F0764E573f2E0d45Afa28199)
            beacon: PAU_BEACON,
            // facet: SWAP_ASSET_FACET (0x68A6f3b1d189d00A226A8C710B45a4bb93A74B79)
            facet:  SWAP_ASSET_FACET
        });

        // ---------- Register the Spark Controller and Rate Limits in BeamState on Mainnet and Pair the Operator Multisig as a cBEAM ----------
        // Forum: TBD

        // ---------- Register the Test Halo Controller and Rate Limits in BeamState on Mainnet and Pair the Operator Multisig as a cBEAM ----------
        // Forum: TBD

        // ---------- DAO Resolution to appoint Fortification Foundation as supervisor of RWAF ----------
        // Forum: https://forum.skyeco.com/t/dao-resolution-rwa-foundation-service-provider-changes/22866/3
        // Forum: https://forum.skyeco.com/t/dao-resolution-rwa-foundation-service-provider-changes/22866/4

        // Approve DAO Resolution with hash bafkreidxmwchm5ri7obcsjnvtppr5ghhbi6e5p7nxmxjfdn6kkk7xjivgy
        // Note: see `dao_resolutions` public variable declared above

        // ---------- DAO Resolution to appoint Fortification Foundation as supervisor of TACO ----------
        // Forum: https://forum.skyeco.com/t/dao-resolution-taco-foundation-supervisor-changes/28429
        // Forum: https://forum.skyeco.com/t/dao-resolution-taco-foundation-supervisor-changes/28429/2

        // Approve DAO Resolution with hash bafkreianvb4nd5wohxnhfu23fhnrrekgoozcexvkkdac25pazc27o2ugpe
        // Note: see `dao_resolutions` public variable declared above

        // ---------- Test Halo Spell ----------
        // Forum: TBD

        // TBD

        // ---------- Update SafeHarbor Agreement ----------
        // Forum: TBD

        // TBD

        // ---------- Spark Proxy Spell ----------
        // Forum: https://forum.skyeco.com/t/december-3-2026-proposed-changes-to-spark-for-upcoming-spell/28472
        // Poll: https://snapshot.org/#/s:sparkfi.eth/proposal/0x3cbcaa49797502d27203d7c9c07091a20949a50ec98413440cd40a2de9e8eaf2
        // Poll: https://snapshot.org/#/s:sparkfi.eth/proposal/0x288d28415e2528df44c1fe7fecc4df6a44c839b0f62045a62aaee35281495f20
        // Poll: https://snapshot.org/#/s:sparkfi.eth/proposal/0x097831cb52e6a9287a0d9f47b21de99b194d0846320585f7f29d4a35a2dd29a1
        // Atlas: https://sky-atlas.io/#ea73f176-0b94-4e93-b1ee-ca498ac5a6c6
        // Atlas: https://sky-atlas.io/#dfa483c7-5adb-480e-9f82-c97cf4d0f74e
        // Poll: https://snapshot.org/#/s:sparkfi.eth/proposal/0xabde0f78f58d6c910c0160507680abf9ced827e5f6dea9bc6a227b1d677c9a1f
        // Poll: https://snapshot.org/#/s:sparkfi.eth/proposal/0xe06fa91d24ed8062f5295073697c01613020b4d4eeb36c0f6c995530a94c5206

        // Whitelist Spark spell with address TBD and codehash TBD in SPARK_STARGUARD, direct execution: TBD

        // ---------- Osero Proxy Spell ----------
        // Forum: https://forum.skyeco.com/t/december-3-2026-proposed-changes-to-osero-for-upcoming-spell/28433
        // Poll: https://vote.sky.money/polling/QmcSj3Aa

        // Whitelist Osero spell with address 0x23746C0C71a05428a59f4EF05dd45671E1f46d06 and codehash 0x343a3665092e8d32e9b73a7bd1b5f497c7547c4adc6f77152f09ae1129cb304b in OSERO_STARGUARD, direct execution: No
        StarGuardLike(OSERO_STARGUARD).plot(OSERO_SPELL, OSERO_SPELL_HASH);
    }
}

contract DssSpell is DssExec {
    constructor() DssExec(block.timestamp + 30 days, address(new DssSpellAction())) {}
}
