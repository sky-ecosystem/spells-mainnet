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

interface BeamStateLike {
    function addCBeam(address cBeam) external;
    function addRateLimits(address rateLimits_) external;
    function setCBeamForRateLimits(address rateLimits_, address cBeam) external;
    function addController(address controller) external;
    function setCBeamForController(address controller, address cBeam) external;
    function addInitControllerActions(bytes calldata data, address controller) external returns (bytes32 key);
    function addInitRateLimits(bytes32 key, address rateLimits_, uint256 maxAmount, uint256 slope) external;
}

interface ControllerLike {
    function removeIntegrations(bytes32[] calldata ids) external;
}

interface StarGuardLike {
    function plot(address addr_, bytes32 tag_) external;
}

interface SubProxyLike {
    function exec(address target, bytes calldata args) external payable returns (bytes memory out);
}

interface SubProxyMethodsLike {
    function transfer(address token, address to, uint256 amount) external;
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
    address internal immutable MCD_IAM_AUTO_LINE     = DssExecLib.autoLine();
    address internal immutable MKR_SKY               = DssExecLib.getChangelogAddress("MKR_SKY");
    address internal immutable PAU_BEACON            = DssExecLib.getChangelogAddress("PAU_BEACON");
    address internal immutable SPARK_STARGUARD       = DssExecLib.getChangelogAddress("SPARK_STARGUARD");
    address internal immutable OSERO_STARGUARD       = DssExecLib.getChangelogAddress("OSERO_STARGUARD");
    address internal immutable PAS_STATE             = DssExecLib.getChangelogAddress("PAS_STATE");
    address internal immutable SAFE_HARBOR_AGREEMENT = DssExecLib.getChangelogAddress("SAFE_HARBOR_AGREEMENT");
    address internal immutable USDS                  = DssExecLib.getChangelogAddress("USDS");
    address internal immutable SUBPROXY_METHODS      = DssExecLib.getChangelogAddress("SUBPROXY_METHODS");
    address internal immutable GROVE_SUBPROXY        = DssExecLib.getChangelogAddress("GROVE_SUBPROXY");

    // ---------- Wallets ----------
    address internal constant GROVE_FOUNDATION = 0xE3EC4CC359E68c9dCE15Bf667b1aD37Df54a5a42;

    address internal constant NFAT_PRIME_FACET = 0x74d139d6e730F29D62F2Acc6A3b59dF2f2d6D9A8;
    address internal constant NFAT_HALO_FACET  = 0xFB0b4Ff6507d57a0ac7BD10b53C1F2De827F87C1;
    address internal constant SWAP_ASSET_FACET = 0x68A6f3b1d189d00A226A8C710B45a4bb93A74B79;

    address internal constant SPARK_PAS_CBEAM           = 0x492aae70E59551768BAF3c7159d3f951B6ed76Fe;
    address internal constant SPARK_SLL_PAU_RATE_LIMITS = 0x03ab480f320fdb14a2e17eD7aaE230acf7bA7661;
    address internal constant SPARK_SLL_PAU_CONTROLLER  = 0x27d6e586b81ec506B620D80Dfd59eB810dC1e988;

    address internal constant TEST_HALO_PAS_CBEAM   = 0x5913E9E1E5833Fd942957b094eBbA55743ccf95E;
    address internal constant TEST_HALO_RATE_LIMITS = 0x372d6D3f411039B2341203EAB3CCC89D799aC0AE;
    address internal constant TEST_HALO_CONTROLLER  = 0x37F628D95ceC5aDA038A1cca734573dbcb79d1cB;

    // ---------- Spark Spell ----------
    address internal constant SPARK_SPELL      = 0x369179a14F5911DFD5EA84893D39b3BD66dC6e64;
    bytes32 internal constant SPARK_SPELL_HASH = 0xa79fa12f9c40f212c2e23ae31a045041e22babea4520f92a234c845ee53af6f7;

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
        // Poll: https://vote.sky.money/polling/QmZuSMk6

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

        // ---------- Grove Funds Transfer ----------
        // Forum: https://forum.skyeco.com/t/bootstrapping-governance-poll-december-1-2026-temporary-use-of-genesis-capital-by-grove/28555
        // Poll: https://vote.sky.money/polling/QmWCEXGG

        // Execute SUBPROXY_METHODS in GROVE_SUBPROXY to transfer 5 million USDS to the Grove Foundation Multisig at 0xE3EC4CC359E68c9dCE15Bf667b1aD37Df54a5a42
        SubProxyLike(GROVE_SUBPROXY).exec(
            SUBPROXY_METHODS,
            abi.encodeWithSelector(SubProxyMethodsLike.transfer.selector, USDS, GROVE_FOUNDATION, 5 * MILLION * WAD)
        );

        // ---------- Whitelist NFATPrimeFacet and NFATHaloFacet on Sky Beacon ----------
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

        // ---------- Register SwapAssetFacet and Activate cBEAM for Spark's SLL DPAU ----------
        // Forum: https://forum.skyeco.com/t/technical-scope-to-register-swapassetfacet-and-spark-s-sll-dpau-cbeam-activation/28517
        // Poll: https://vote.sky.money/polling/Qmb95zHS

        // Whitelist SwapAssetFacet on the Ethereum DPAU Beacon
        // Note: This is subtitle and the actions are following below

        // Call BeaconConfig.setSwapAssetIntegration with the following arguments:
        BeaconConfig.setSwapAssetIntegration({
            // beacon: PAU_BEACON (0x829dC2b7E94B1954F0764E573f2E0d45Afa28199)
            beacon: PAU_BEACON,
            // facet: 0x68A6f3b1d189d00A226A8C710B45a4bb93A74B79
            facet:  SWAP_ASSET_FACET
        });

        // Activate cBEAM for Spark's Ethereum SLL DPAU
        // Note: This is subtitle and the actions are following below

        // Call PAS_STATE.addCBeam with the following arguments:
        BeamStateLike(PAS_STATE).addCBeam(
            // cBeam: 0x492aae70E59551768BAF3c7159d3f951B6ed76Fe
            SPARK_PAS_CBEAM
        );

        // Call PAS_STATE.addRateLimits with the following arguments:
        BeamStateLike(PAS_STATE).addRateLimits(
            // rateLimits_: 0x03ab480f320fdb14a2e17eD7aaE230acf7bA7661
            SPARK_SLL_PAU_RATE_LIMITS
        );

        // Call PAS_STATE.setCBeamForRateLimits with the following arguments:
        BeamStateLike(PAS_STATE).setCBeamForRateLimits(
            // rateLimits_: 0x03ab480f320fdb14a2e17eD7aaE230acf7bA7661
            SPARK_SLL_PAU_RATE_LIMITS,
            // cBeam: 0x492aae70E59551768BAF3c7159d3f951B6ed76Fe
            SPARK_PAS_CBEAM
        );

        // Call PAS_STATE.addController with the following arguments:
        BeamStateLike(PAS_STATE).addController(
            // controller: 0x27d6e586b81ec506B620D80Dfd59eB810dC1e988
            SPARK_SLL_PAU_CONTROLLER
        );

        // Call PAS_STATE.setCBeamForController with the following arguments:
        BeamStateLike(PAS_STATE).setCBeamForController(
            // controller: 0x27d6e586b81ec506B620D80Dfd59eB810dC1e988
            SPARK_SLL_PAU_CONTROLLER,
            // cBeam: 0x492aae70E59551768BAF3c7159d3f951B6ed76Fe
            SPARK_PAS_CBEAM
        );

        // Call PAS_STATE.addInitControllerActions with the following arguments:
        bytes32[] memory swapAssetIntegrationIds = new bytes32[](1);
        swapAssetIntegrationIds[0] = "SWAP_ASSET_FACET";
        BeamStateLike(PAS_STATE).addInitControllerActions(
            // data: ABI-encoded removeIntegrations(bytes32[]) with SWAP_ASSET_FACET as the sole integration ID
            abi.encodeCall(ControllerLike.removeIntegrations, (swapAssetIntegrationIds)),
            // controller: 0x27d6e586b81ec506B620D80Dfd59eB810dC1e988
            SPARK_SLL_PAU_CONTROLLER
        );

        // Configure the initial USDS-to-USDT swap rate limit in PAS
        // Note: This is subtitle and the actions are following below

        // Call PAS_STATE.addInitRateLimits with the following arguments:
        BeamStateLike(PAS_STATE).addInitRateLimits({
            // key: 0x5f00748b7c4ab712176d8c8fd5aa13827a010c43b3c624cfa4caf56fc588b39e
            key:         0x5f00748b7c4ab712176d8c8fd5aa13827a010c43b3c624cfa4caf56fc588b39e,
            // rateLimits_: 0x03ab480f320fdb14a2e17eD7aaE230acf7bA7661
            rateLimits_: SPARK_SLL_PAU_RATE_LIMITS,
            // maxAmount: 10 million USDS
            maxAmount:   10 * MILLION * WAD,
            // slope: 200 million USDS per day
            slope:       200 * MILLION * WAD / 1 days
        });

        // Configure the initial USDT-to-USDS swap rate limit in PAS
        // Note: This is subtitle and the actions are following below

        // Call PAS_STATE.addInitRateLimits with the following arguments:
        BeamStateLike(PAS_STATE).addInitRateLimits({
            // key: 0xc2c667eed28a94ce69475599aa8145917a447a9c6259b084a78e763dc090c294
            key:         0xc2c667eed28a94ce69475599aa8145917a447a9c6259b084a78e763dc090c294,
            // rateLimits_: 0x03ab480f320fdb14a2e17eD7aaE230acf7bA7661
            rateLimits_: SPARK_SLL_PAU_RATE_LIMITS,
            // maxAmount: 10 million USDT
            maxAmount:   10 * MILLION * 10 ** 6,
            // slope: 200 million USDT per day
            slope:       200 * MILLION * 10 ** 6 / 1 days
        });

        // ---------- Activate cBEAM for Test Halo's DPAU ----------
        // Forum: https://forum.skyeco.com/t/technical-scope-for-test-halo-cbeam-activation/28544
        // Poll: https://vote.sky.money/polling/Qmb95zHS

        // Call PAS_STATE.addCBeam with the following arguments:
        BeamStateLike(PAS_STATE).addCBeam(
            // cBeam: 0x5913E9E1E5833Fd942957b094eBbA55743ccf95E
            TEST_HALO_PAS_CBEAM
        );

        // Call PAS_STATE.addRateLimits with the following arguments:
        BeamStateLike(PAS_STATE).addRateLimits(
            // rateLimits_: 0x372d6D3f411039B2341203EAB3CCC89D799aC0AE
            TEST_HALO_RATE_LIMITS
        );

        // Call PAS_STATE.addController with the following arguments:
        BeamStateLike(PAS_STATE).addController(
            // controller: 0x37F628D95ceC5aDA038A1cca734573dbcb79d1cB
            TEST_HALO_CONTROLLER
        );

        // Call PAS_STATE.setCBeamForRateLimits with the following arguments:
        BeamStateLike(PAS_STATE).setCBeamForRateLimits(
            // rateLimits_: 0x372d6D3f411039B2341203EAB3CCC89D799aC0AE
            TEST_HALO_RATE_LIMITS,
            // cBeam: 0x5913E9E1E5833Fd942957b094eBbA55743ccf95E
            TEST_HALO_PAS_CBEAM
        );

        // Call PAS_STATE.setCBeamForController with the following arguments:
        BeamStateLike(PAS_STATE).setCBeamForController(
            // controller: 0x37F628D95ceC5aDA038A1cca734573dbcb79d1cB
            TEST_HALO_CONTROLLER,
            // cBeam: 0x5913E9E1E5833Fd942957b094eBbA55743ccf95E
            TEST_HALO_PAS_CBEAM
        );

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

        // ---------- Update SafeHarbor Agreement ----------
        // Atlas: https://sky-atlas.io/#fcd868db-4a91-4ee0-baf5-1ebd40fc651e

        // Note: Code below is generated via Safe Harbor script, thus the formatting may be different than the usual spell instructions format
        bytes[] memory calldatas = new bytes[](2);

        // Add accounts to eip155:1 chain: 0x74d139d6e730F29D62F2Acc6A3b59dF2f2d6D9A8 (scope=0), 0xFB0b4Ff6507d57a0ac7BD10b53C1F2De827F87C1 (scope=0), 0x68A6f3b1d189d00A226A8C710B45a4bb93A74B79 (scope=0), 0x02Cb9629B0806b11202C59433eCe4e664C521128 (scope=0), 0x6DDe998F76DdbBb71AC0FB6232a31f857729081C (scope=2), 0x0A709F4cD17cB7786b4F715BdAD2d6360eA31Cea (scope=2), 0x2ABf3A4d45Ad58c6e44897e117b4A173DfD76317 (scope=2), 0x73EE3d0398BaF9ef5731Eb35ea7BFa7B741067b4 (scope=2), 0x099a9044c1e9e621A607Ab3a58dd302966788bB5 (scope=2)
        calldatas[0] = hex'46c2b7340000000000000000000000000000000000000000000000000000000000000040000000000000000000000000000000000000000000000000000000000000008000000000000000000000000000000000000000000000000000000000000000086569703135353a310000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000009000000000000000000000000000000000000000000000000000000000000012000000000000000000000000000000000000000000000000000000000000001c00000000000000000000000000000000000000000000000000000000000000260000000000000000000000000000000000000000000000000000000000000030000000000000000000000000000000000000000000000000000000000000003a0000000000000000000000000000000000000000000000000000000000000044000000000000000000000000000000000000000000000000000000000000004e00000000000000000000000000000000000000000000000000000000000000580000000000000000000000000000000000000000000000000000000000000062000000000000000000000000000000000000000000000000000000000000000400000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000002a3078373464313339643665373330463239443632463241636336413362353964463266326436443941380000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000400000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000002a3078464230623446663635303764353761306163374244313062353343314632446538323746383743310000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000400000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000002a3078363841366633623164313839643030413232364138433731304234356134626239334137344237390000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000400000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000002a3078303243623936323942303830366231313230324335393433336543653465363634433532313132380000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000400000000000000000000000000000000000000000000000000000000000000002000000000000000000000000000000000000000000000000000000000000002a3078364444653939384637364464624262373141433046423632333261333166383537373239303831430000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000400000000000000000000000000000000000000000000000000000000000000002000000000000000000000000000000000000000000000000000000000000002a3078304137303946346344313763423737383662344637313542644144326436333630654133314365610000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000400000000000000000000000000000000000000000000000000000000000000002000000000000000000000000000000000000000000000000000000000000002a3078324142663341346434354164353863366534343839376531313762344131373344664437363331370000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000400000000000000000000000000000000000000000000000000000000000000002000000000000000000000000000000000000000000000000000000000000002a3078373345453364303339384261463965663537333145623335656137424661374237343130363762340000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000400000000000000000000000000000000000000000000000000000000000000002000000000000000000000000000000000000000000000000000000000000002a30783039396139303434633165396536323141363037416233613538646433303239363637383862423500000000000000000000000000000000000000000000';

        // Add accounts to eip155:42161 chain: 0xd4E518B9874a3DFa5EcE965342b51e6CCc3c216F (scope=0), 0x06EC2e7548CD07cEEEe5217c75F832bcbAd23ddE (scope=2), 0xB6425948aD24da14eDEA099c9941Ce79467a0893 (scope=2), 0x87283A01Ea95c419823e25dF9873d75B69a26cD6 (scope=0), 0x07E815d85C633513046F414fA615cfc9c52369EF (scope=0), 0xE86548955Ced4d942C794AC506736769Efc18178 (scope=0), 0xa293a5CAdC903B005af0cc531BFEEc05213d233C (scope=0), 0x56220DA4409CA775d574EF3E28Ab584E9c089e9a (scope=0), 0x0260Cd3aC811928696f36c1ff085823c21B4D671 (scope=0)
        calldatas[1] = hex'46c2b73400000000000000000000000000000000000000000000000000000000000000400000000000000000000000000000000000000000000000000000000000000080000000000000000000000000000000000000000000000000000000000000000c6569703135353a343231363100000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000009000000000000000000000000000000000000000000000000000000000000012000000000000000000000000000000000000000000000000000000000000001c00000000000000000000000000000000000000000000000000000000000000260000000000000000000000000000000000000000000000000000000000000030000000000000000000000000000000000000000000000000000000000000003a0000000000000000000000000000000000000000000000000000000000000044000000000000000000000000000000000000000000000000000000000000004e00000000000000000000000000000000000000000000000000000000000000580000000000000000000000000000000000000000000000000000000000000062000000000000000000000000000000000000000000000000000000000000000400000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000002a3078643445353138423938373461334446613545634539363533343262353165364343633363323136460000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000400000000000000000000000000000000000000000000000000000000000000002000000000000000000000000000000000000000000000000000000000000002a3078303645433265373534384344303763454545653532313763373546383332626362416432336464450000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000400000000000000000000000000000000000000000000000000000000000000002000000000000000000000000000000000000000000000000000000000000002a3078423634323539343861443234646131346544454130393963393934314365373934363761303839330000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000400000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000002a3078383732383341303145613935633431393832336532356446393837336437354236396132366344360000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000400000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000002a3078303745383135643835433633333531333034364634313466413631356366633963353233363945460000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000400000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000002a3078453836353438393535436564346439343243373934414335303637333637363945666331383137380000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000400000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000002a3078613239336135434164433930334230303561663063633533314246454563303532313364323333430000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000400000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000002a3078353632323044413434303943413737356435373445463345323841623538344539633038396539610000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000400000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000002a30783032363043643361433831313932383639366633366331666630383538323363323142344436373100000000000000000000000000000000000000000000';

        _updateSafeHarbor(calldatas);

        // ---------- Test Halo Proxy Spell ----------
        // Forum: https://forum.skyeco.com/t/technical-scope-for-the-test-halo-launch-and-nfat-facility-initialization/28543
        // Poll: https://vote.sky.money/polling/QmcSj3Aa
        // Poll: https://vote.sky.money/polling/Qmb95zHS

        // Note: The following steps outline the expected spell items from the Test Halo Spell
        // Note: Since the actions cannot be executed from the core spell, these will be done inside of Test Halo spell
        // Call PAUInit.init with the following arguments:
        // inst.accessControls: 0x241c83227a30D5C28Ab8641F99B2708ffb8B11e7
        // inst.almProxy: 0xBEE5C2E8436e9834e6890A528E5B294D93b2Eec7
        // inst.beacon: 0x829dC2b7E94B1954F0764E573f2E0d45Afa28199
        // inst.controller: 0x37F628D95ceC5aDA038A1cca734573dbcb79d1cB
        // inst.rateLimits: 0x372d6D3f411039B2341203EAB3CCC89D799aC0AE
        // integrationIds: [bytes32("NFAT_HALO_FACET")]
        // Call AdministeredAgentInit.init with the following arguments:
        // agent: 0x1BbfC98a7d11E007CFA4119f8014Df42A4D55577
        // p.admins: []
        // p.actors: [0xfc6C70F76143565989385aB6B7F5acFa351c04e5]
        // p.grantors: []
        // p.revokers: [0xAc18FBCA42aC8cE3A22a5B057c88A877AAB38DFd]
        // Call PAUInit.addAllocator with the following arguments:
        // inst: Test Halo PAUInstance defined above
        // agent: 0x1BbfC98a7d11E007CFA4119f8014Df42A4D55577
        // Call nfatHalo_setMaxAnnualGrowthRate on Test Halo Controller with the following arguments:
        // facility: 0x02Cb9629B0806b11202C59433eCe4e664C521128
        // maxAnnualGrowthRate: 0.2e18 (20%)
        // Call setRateLimitData on Test Halo RateLimits for NFAT Issuance to Osero with the following arguments:
        // key: 0x1b3adcdc77e43fd4c06a965d4563cdb2e9c758e7c3320092a9be7313f33a48c7
        // maxAmount: 5,000,000 USDS
        // slope: 1,000,000 USDS/day
        // Call setRateLimitData on Test Halo RateLimits for NFAT Principal Repayment with the following arguments:
        // key: 0x52fd2c3f2939dbfc437a1bfc33c0ec043b8e0b62ddd3ca514f8d571a9b8d784e
        // maxAmount: 50,000,000 USDS
        // slope: 50,000,000 USDS/day
        // Call setRateLimitData on Test Halo RateLimits for NFAT Interest Repayment with the following arguments:
        // key: 0x4e9d99704b5f09052f571cd68857ba0c4a95f8d7549e01d1615a741ca0b49ad0
        // maxAmount: 1,000,000 USDS
        // slope: 1,000,000 USDS/day
        // Call NFATInit.init with the following arguments:
        // facility_: 0x02Cb9629B0806b11202C59433eCe4e664C521128
        // cfg.gem: 0xdC035D45d973E3EC169d2276DDab16f1e407384F
        // cfg.name: "Pilot Test Allocation"
        // cfg.symbol: "$PTA"
        // cfg.almProxy: 0xBEE5C2E8436e9834e6890A528E5B294D93b2Eec7
        // cfg.identityNetwork: address(0)
        // cfg.baseURI: ""
        // cfg.freezers: [0xAc18FBCA42aC8cE3A22a5B057c88A877AAB38DFd]
        // Call PASAuthorizeInPAU.authorize with the following arguments:
        // configurator: 0xb7E61Df6CAb0A51E9A5dab1A7DD3f942dDe5b929
        // accessControls: 0x241c83227a30D5C28Ab8641F99B2708ffb8B11e7
        // rateLimits: 0x372d6D3f411039B2341203EAB3CCC89D799aC0AE

        // Whitelist Test Halo spell with address TBD and codehash TBD in TEST_HALO_STARGUARD, direct execution: TBD
        // Action TBD

        // ---------- Spark Proxy Spell ----------
        // Forum: https://forum.skyeco.com/t/december-3-2026-proposed-changes-to-spark-for-upcoming-spell/28472
        // Forum: https://forum.skyeco.com/t/december-3-2026-proposed-changes-to-spark-for-upcoming-spell/28472/2
        // Forum: https://forum.skyeco.com/t/december-3-2026-proposed-changes-to-spark-for-upcoming-spell/28472/9
        // Poll: https://snapshot.org/#/s:sparkfi.eth/proposal/0x3cbcaa49797502d27203d7c9c07091a20949a50ec98413440cd40a2de9e8eaf2
        // Poll: https://snapshot.org/#/s:sparkfi.eth/proposal/0x288d28415e2528df44c1fe7fecc4df6a44c839b0f62045a62aaee35281495f20
        // Poll: https://snapshot.org/#/s:sparkfi.eth/proposal/0x097831cb52e6a9287a0d9f47b21de99b194d0846320585f7f29d4a35a2dd29a1
        // Atlas: https://sky-atlas.io/#ea73f176-0b94-4e93-b1ee-ca498ac5a6c6
        // Atlas: https://sky-atlas.io/#dfa483c7-5adb-480e-9f82-c97cf4d0f74e
        // Poll: https://snapshot.org/#/s:sparkfi.eth/proposal/0xabde0f78f58d6c910c0160507680abf9ced827e5f6dea9bc6a227b1d677c9a1f
        // Poll: https://snapshot.org/#/s:sparkfi.eth/proposal/0xe06fa91d24ed8062f5295073697c01613020b4d4eeb36c0f6c995530a94c5206
        // Poll: https://snapshot.box/#/s:sparkfi.eth/proposal/0x54da1c4607e67aac0b74bc8b1f9f510d832e14a56c50a0432cb755151f790dec
        // Poll: https://snapshot.box/#/s:sparkfi.eth/proposal/0xe5ce326652237b01330131d3b5ef2dd682c5be506a59a63474a3af053969c2df

        // Whitelist Spark spell with address 0x369179a14F5911DFD5EA84893D39b3BD66dC6e64 and codehash 0xa79fa12f9c40f212c2e23ae31a045041e22babea4520f92a234c845ee53af6f7 in SPARK_STARGUARD, direct execution: No
        StarGuardLike(SPARK_STARGUARD).plot(SPARK_SPELL, SPARK_SPELL_HASH);

        // ---------- Osero Proxy Spell ----------
        // Forum: https://forum.skyeco.com/t/december-3-2026-proposed-changes-to-osero-for-upcoming-spell/28433
        // Poll: https://vote.sky.money/polling/QmcSj3Aa

        // Whitelist Osero spell with address 0x23746C0C71a05428a59f4EF05dd45671E1f46d06 and codehash 0x343a3665092e8d32e9b73a7bd1b5f497c7547c4adc6f77152f09ae1129cb304b in OSERO_STARGUARD, direct execution: No
        StarGuardLike(OSERO_STARGUARD).plot(OSERO_SPELL, OSERO_SPELL_HASH);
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
