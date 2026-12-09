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

import "./DssSpell.t.base.sol";
import { BeaconConfig } from "./dependencies/diamond-pau/libraries/BeaconConfig.sol";
import { IEnumerableIntegrations } from "./dependencies/diamond-pau/interfaces/IEnumerableIntegrations.sol";

interface L2Spell {
    function dstDomain() external returns (bytes32);
    function gateway() external returns (address);
}

interface L2Gateway {
    function validDomains(bytes32) external returns (uint256);
}

interface BridgeLike {
    function l2TeleportGateway() external view returns (address);
}

interface SpellActionLike {
    function dao_resolutions() external view returns (string memory);
}

interface LineMomLike {
    function ilks(bytes32 ilk) external view returns (uint256);
    function wipe(bytes32 ilk) external returns (uint256);
}

interface PASBeamStateTestLike is PASBeamStateLike {
    function initControllerActions(bytes32 key, address controller) external view returns (uint256);
    function isControllerActionEnabled(bytes32 key, address controller) external view returns (bool);
}

interface PASConfiguratorTestLike is PASConfiguratorLike {
    function callControllerAction(address controller, bytes calldata data) external returns (bytes memory);
}

interface PauControllerTestLike {
    function accessControls() external view returns (address);
    function proxy() external view returns (address);
    function rateLimits() external view returns (address);
    function updateIntegrations(bytes32[] calldata ids) external;
    function removeIntegrations(bytes32[] calldata ids) external;
    function getConfig(bytes32 integrationId) external view returns (BeaconTestLike.IntegrationConfig memory);
}

interface SwapAssetFacetTestLike {
    function getInitiateSwapRateLimitKey(
        address assetOut,
        address counterpartyProxy,
        address counterpartyController,
        address assetIn
    ) external pure returns (bytes32);
}

interface RateLimitsTestLike is RateLimitsLike {
    function setRateLimitData(bytes32 key, uint256 maxAmount, uint256 slope) external;
}

interface AccessControlTestLike {
    function grantRole(bytes32 role, address account) external;
}

contract DssSpellTest is DssSpellTestBase {
    using stdStorage for StdStorage;

    // DO NOT TOUCH THE FOLLOWING TESTS, THEY SHOULD BE RUN ON EVERY SPELL
    function testGeneral() public {
        _testGeneral();
    }

    function testOfficeHours() public {
        _testOfficeHours();
    }

    function testCastOnTime() public {
        _testCastOnTime();
    }

    function testNextCastTime() public {
        _testNextCastTime();
    }

    function testRevertIfNotScheduled() public {
        _testRevertIfNotScheduled();
    }

    function testUseEta() public {
        _testUseEta();
    }

    function testContractSize() public skippedWhenDeployed {
        _testContractSize();
    }

    function testDeployCost() public skippedWhenDeployed {
        _testDeployCost();
    }

    function testBytecodeMatches() public skippedWhenNotDeployed {
        _testBytecodeMatches();
    }

    function testCastCost() public {
        _testCastCost();
    }

    function testChainlogIntegrity() public {
        _testChainlogIntegrity();
    }

    function testChainlogValues() public {
        _testChainlogValues();
    }

    function testSafeHarborOwnership() public {
        _testSafeHarborOwnership();
    }

    function testSafeHarborUpdateSelectors() public {
        _testSafeHarborUpdateSelectors();
    }

    function testSplitter() public {
        _testSplitter();
    }

    function testSystemTokens() public {
        _testSystemTokens();
    }

    function testSPBEAMTauAndBudValues() public {
        _testSPBEAMTauAndBudValues();
    }

    function testAutoLineExecAfterEverySetIlkCall() public {
        _testAutoLineExecAfterEverySetIlkCall();
    }

    // Leave this test always enabled as it acts as a config test
    function testPSMs() public {
        _vote(address(spell));
        _scheduleWaitAndCast(address(spell));
        assertTrue(spell.done(), "TestError/spell-not-done");

        // No legacy PSMs remain in the ilk registry.
    }

    // Leave this test always enabled as it acts as a config test
    function testLitePSMs() public {
        _vote(address(spell));
        _scheduleWaitAndCast(address(spell));
        assertTrue(spell.done(), "TestError/spell-not-done");

        bytes32 _ilk;

        // USDC
        _ilk = "LITE-PSM-USDC-A";
        assertEq(addr.addr("PIP_USDC"),            reg.pip(_ilk));
        assertEq(addr.addr("MCD_LITE_PSM_USDC_A"), chainLog.getAddress("MCD_LITE_PSM_USDC_A"));
        _checkLitePsmIlkIntegration(
            LitePsmIlkIntegrationParams({
                ilk:      _ilk,
                pip:      addr.addr("PIP_USDC"),
                litePsm:  addr.addr("MCD_LITE_PSM_USDC_A"),
                pocket:   addr.addr("MCD_LITE_PSM_USDC_A_POCKET"),
                bufUnits: 800_000_000,
                tinBps:             0,
                toutBps:            0
            })
        );
    }

    // END OF TESTS THAT SHOULD BE RUN ON EVERY SPELL

    // TESTS BELOW CAN BE ENABLED/DISABLED ON DEMAND

    function testOracleList() public skipped { // TODO: check if this test can be removed for good.
        // address ORACLE_WALLET01 = 0x4D6fbF888c374D7964D56144dE0C0cFBd49750D3;

        //assertEq(OsmAbstract(0xF15993A5C5BE496b8e1c9657Fd2233b579Cd3Bc6).wards(ORACLE_WALLET01), 0);

        //_vote(address(spell));
        //_scheduleWaitAndCast(address(spell));
        //assertTrue(spell.done());

        //assertEq(OsmAbstract(0xF15993A5C5BE496b8e1c9657Fd2233b579Cd3Bc6).wards(ORACLE_WALLET01), 1);
    }

    function testRemovedChainlogKeys() public skipped { // add the `skipped` modifier to skip
        string[4] memory removedKeys = [
            "MCD_PSM_USDC_A",
            "MCD_JOIN_PSM_USDC_A",
            "MCD_CLIP_PSM_USDC_A",
            "MCD_CLIP_CALC_PSM_USDC_A"
        ];

        for (uint256 i = 0; i < removedKeys.length; i++) {
            try chainLog.getAddress(_stringToBytes32(removedKeys[i])) {
            } catch Error(string memory errmsg) {
                if (_cmpStr(errmsg, "dss-chain-log/invalid-key")) {
                    revert(_concat("TestError/key-to-remove-does-not-exist: ", removedKeys[i]));
                } else {
                    revert(errmsg);
                }
            }
        }

        _vote(address(spell));
        _scheduleWaitAndCast(address(spell));
        assertTrue(spell.done(), "TestError/spell-not-done");

        for (uint256 i = 0; i < removedKeys.length; i++) {
            try chainLog.getAddress(_stringToBytes32(removedKeys[i])) {
                revert(_concat("TestError/key-not-removed: ", removedKeys[i]));
            } catch Error(string memory errmsg) {
                assertTrue(
                    _cmpStr(errmsg, "dss-chain-log/invalid-key"),
                    _concat("TestError/key-not-removed: ", removedKeys[i])
                );
            } catch {
                revert(_concat("TestError/unknown-reason: ", removedKeys[i]));
            }
        }
    }

    function testAddedChainlogKeys() public skipped { // add the `skipped` modifier to skip
        string[2] memory addedKeys = [
            "TEST_HALO_SUBPROXY",
            "TEST_HALO_STARGUARD"
        ];

        for(uint256 i = 0; i < addedKeys.length; i++) {
            vm.expectRevert("dss-chain-log/invalid-key");
            chainLog.getAddress(_stringToBytes32(addedKeys[i]));
        }

        _vote(address(spell));
        _scheduleWaitAndCast(address(spell));
        assertTrue(spell.done(), "TestError/spell-not-done");

        for(uint256 i = 0; i < addedKeys.length; i++) {
            assertEq(
                chainLog.getAddress(_stringToBytes32(addedKeys[i])),
                addr.addr(_stringToBytes32(addedKeys[i])),
                string.concat(_concat("testNewChainlogKeys/chainlog-key-mismatch: ", addedKeys[i]))
            );
        }
    }

    function testCollateralIntegrations() public skipped { // add the `skipped` modifier to skip
        _vote(address(spell));
        _scheduleWaitAndCast(address(spell));
        assertTrue(spell.done(), "TestError/spell-not-done");

        // Insert new collateral tests here
        _checkIlkIntegration(
            "GNO-A",
            GemJoinAbstract(addr.addr("MCD_JOIN_GNO_A")),
            ClipAbstract(addr.addr("MCD_CLIP_GNO_A")),
            addr.addr("PIP_GNO"),
            true, /* _isOSM */
            true, /* _checkLiquidations */
            false /* _transferFee */
        );
    }

    function testIlkClipper() public skipped {  // add the `skipped` modifier to skip
        _vote(address(spell));
        _scheduleWaitAndCast(address(spell));
        assertTrue(spell.done(), "TestError/spell-not-done");

       _checkIlkClipper(
            "GUNIV3DAIUSDC1-A",
            GemJoinAbstract(addr.addr("MCD_JOIN_GUNIV3DAIUSDC1_A")),
            ClipAbstract(addr.addr("MCD_CLIP_GUNIV3DAIUSDC1_A")),
            addr.addr("MCD_CLIP_CALC_GUNIV3DAIUSDC1_A"),
            OsmAbstract(addr.addr("PIP_GUNIV3DAIUSDC1")),
            1_000 * WAD
        );

        _checkIlkClipper(
            "GUNIV3DAIUSDC2-A",
            GemJoinAbstract(addr.addr("MCD_JOIN_GUNIV3DAIUSDC2_A")),
            ClipAbstract(addr.addr("MCD_CLIP_GUNIV3DAIUSDC2_A")),
            addr.addr("MCD_CLIP_CALC_GUNIV3DAIUSDC2_A"),
            OsmAbstract(addr.addr("PIP_GUNIV3DAIUSDC2")),
            1_000 * WAD
        );
    }

    function testLockstakeIlkIntegration() public skipped { // add the `skipped` modifier to skip
        _vote(address(spell));
        _scheduleWaitAndCast(address(spell));
        assertTrue(spell.done(), "TestError/spell-not-done");

        _checkLockstakeIlkIntegration(
            LockstakeIlkParams({
                ilk:    "LSEV2-SKY-A",
                fee:    0,
                pip:    addr.addr("LOCKSTAKE_ORACLE"),
                lssky:  addr.addr("LOCKSTAKE_SKY"),
                engine: addr.addr("LOCKSTAKE_ENGINE"),
                clip:   addr.addr("LOCKSTAKE_CLIP"),
                calc:   addr.addr("LOCKSTAKE_CLIP_CALC"),
                farm:   addr.addr("REWARDS_LSSKY_SKY"),
                rToken: addr.addr("SKY"),
                rDistr: addr.addr("REWARDS_DIST_LSSKY_SKY"),
                rDur:   7 days
            })
        );
    }

    function testAllocatorIntegration() public skipped { // add the `skipped` modifier to skip
        AllocatorIntegrationParams[1] memory params = [
            AllocatorIntegrationParams({
                ilk:            "ALLOCATOR-GROVE-A",
                pip:            addr.addr("PIP_ALLOCATOR"),
                registry:       addr.addr("ALLOCATOR_REGISTRY"),
                roles:          addr.addr("ALLOCATOR_ROLES"),
                buffer:         addr.addr("ALLOCATOR_GROVE_A_BUFFER"),
                vault:          addr.addr("ALLOCATOR_GROVE_A_VAULT"),
                allocatorProxy: addr.addr("GROVE_SUBPROXY"),
                owner:          addr.addr("MCD_PAUSE_PROXY")
            })
        ];

        // Sanity checks
        for(uint256 i = 0; i < params.length; i++) {
            require(AllocatorVaultLike(params[i].vault).ilk()      == params[i].ilk,         "AllocatorInit/vault-ilk-mismatch");
            require(AllocatorVaultLike(params[i].vault).roles()    == params[i].roles,       "AllocatorInit/vault-roles-mismatch");
            require(AllocatorVaultLike(params[i].vault).buffer()   == params[i].buffer,      "AllocatorInit/vault-buffer-mismatch");
            require(AllocatorVaultLike(params[i].vault).vat()      == address(vat),          "AllocatorInit/vault-vat-mismatch");
            require(AllocatorVaultLike(params[i].vault).usdsJoin() == address(usdsJoin),     "AllocatorInit/vault-usds-join-mismatch");
            require(AllocatorVaultLike(params[i].vault).wards(params[i].owner) == 1, "TestError/vault-owner-not-authed");
            require(WardsAbstract(params[i].buffer).wards(params[i].owner) == 1, "TestError/buffer-owner-not-authed");

            if (params[i].owner != params[i].allocatorProxy) {
                require(AllocatorVaultLike(params[i].vault).wards(params[i].allocatorProxy) == 0, "TestError/vault-allocator-proxy-authed-early");
                require(WardsAbstract(params[i].buffer).wards(params[i].allocatorProxy) == 0, "TestError/buffer-allocator-proxy-authed-early");
            }
        }

        _vote(address(spell));
        _scheduleWaitAndCast(address(spell));
        assertTrue(spell.done(), "TestError/spell-not-done");

        for(uint256 i = 0; i < params.length; i++) {
            _checkAllocatorIntegration(params[i]);

            // Note: skipped for this onboarding as no operators are added
            // Role and allowance checks - Specific to ALLOCATOR-BLOOM-A only
            // address allocatorOperator = wallets.addr("BLOOM_OPERATOR");
            // assertEq(usds.allowance(params[i].buffer, allocatorOperator), type(uint256).max);
            // assertTrue(AllocatorRolesLike(params[i].roles).hasActionRole("ALLOCATOR-BLOOM-A", params[i].vault, AllocatorVaultLike.draw.selector, 0));
            // assertTrue(AllocatorRolesLike(params[i].roles).hasActionRole("ALLOCATOR-BLOOM-A", params[i].vault, AllocatorVaultLike.wipe.selector, 0));

            // The allocator proxy should be able to call draw() wipe()
            vm.prank(params[i].allocatorProxy);
            AllocatorVaultLike(params[i].vault).draw(1_000 * WAD);
            assertEq(usds.balanceOf(params[i].buffer), 1_000 * WAD);

            vm.warp(block.timestamp + 1);
            jug.drip(params[i].ilk);

            vm.prank(params[i].allocatorProxy);
            AllocatorVaultLike(params[i].vault).wipe(1_000 * WAD);
            assertEq(usds.balanceOf(params[i].buffer), 0);
        }
    }

    function testNewLineMomIlks() public skipped { // add the `skipped` modifier to skip
        bytes32[1] memory ilks = [
            bytes32("ALLOCATOR-GROVE-A")
        ];

        for (uint256 i = 0; i < ilks.length; i++) {
            assertEq(
                LineMomLike(address(lineMom)).ilks(ilks[i]),
                0,
                _concat("testNewLineMomIlks/before-ilk-already-in-lineMom-", ilks[i])
            );
        }

        _vote(address(spell));
        _scheduleWaitAndCast(address(spell));
        assertTrue(spell.done(), "TestError/spell-not-done");

        for (uint256 i = 0; i < ilks.length; i++) {
            assertEq(
                LineMomLike(address(lineMom)).ilks(ilks[i]),
                1,
                _concat("testNewLineMomIlks/after-ilk-not-added-to-lineMom-", ilks[i])
            );

            (uint256 lineBefore,,,,) = autoLine.ilks(ilks[i]);
            assertGt(lineBefore, 0, _concat("testNewLineMomIlks/before-autoLine-not-initialized-", ilks[i]));
            (,,, uint256 ilkVatLineBefore,) = vat.ilks(ilks[i]);
            assertGt(ilkVatLineBefore, 0, _concat("testNewLineMomIlks/before-vat-line-not-initialized-", ilks[i]));

            // Verify governance can trigger an emergency wipe for new onboarded ilks
            vm.prank(chief.hat());
            LineMomLike(address(lineMom)).wipe(ilks[i]);
            (uint256 lineAfter,,,,) = autoLine.ilks(ilks[i]);
            assertEq(lineAfter, 0, _concat("testNewLineMomIlks/after-autoLine-line-not-zero-", ilks[i]));
            (,,, uint256 ilkVatLineAfter,) = vat.ilks(ilks[i]);
            assertEq(ilkVatLineAfter, 0, _concat("testNewLineMomIlks/after-vat-line-not-zero-", ilks[i]));
        }
    }

    function testLerpSurplusBuffer() public skipped { // add the `skipped` modifier to skip
        _vote(address(spell));
        _scheduleWaitAndCast(address(spell));
        assertTrue(spell.done(), "TestError/spell-not-done");

        // Insert new SB lerp tests here

        LerpAbstract lerp = LerpAbstract(lerpFactory.lerps("NAME"));

        uint256 duration = 210 days;
        vm.warp(block.timestamp + duration / 2);
        assertEq(vow.hump(), 60 * MILLION * RAD);
        lerp.tick();
        assertEq(vow.hump(), 75 * MILLION * RAD);
        vm.warp(block.timestamp + duration / 2);
        lerp.tick();
        assertEq(vow.hump(), 90 * MILLION * RAD);
        assertTrue(lerp.done());
    }

    function testEsmAuth() public skipped { // add the `skipped` modifier to skip
        string[1] memory esmAuthorisedContractKeys = [
            "MCD_LITE_PSM_USDC_A_IN_CDT_JAR"
        ];

        for (uint256 i = 0; i < esmAuthorisedContractKeys.length; i++) {
            assertEq(
                WardsAbstract(addr.addr(_stringToBytes32(esmAuthorisedContractKeys[i]))).wards(address(esm)),
                0,
                _concat("TestError/esm-is-ward-before-spell: ", esmAuthorisedContractKeys[i])
            );
        }

        _vote(address(spell));
        _scheduleWaitAndCast(address(spell));
        assertTrue(spell.done(), "TestError/spell-not-done");

        for (uint256 i = 0; i < esmAuthorisedContractKeys.length; i++) {
            assertEq(
                WardsAbstract(addr.addr(_stringToBytes32(esmAuthorisedContractKeys[i]))).wards(address(esm)),
                1,
                _concat("TestError/esm-is-not-ward-after-spell: ", esmAuthorisedContractKeys[i])
            );
        }
    }

    function testOsmReaders() public skipped { // add the `skipped` modifier to skip
        address OSM = addr.addr("PIP_SKY");
        address[4] memory newReaders = [
            addr.addr("MCD_SPOT"),
            addr.addr("LOCKSTAKE_CLIP"),
            addr.addr("CLIPPER_MOM"),
            addr.addr("MCD_END")
        ];

        for (uint256 i = 0; i < newReaders.length; i++) {
            assertEq(OsmAbstract(OSM).bud(newReaders[i]), 0);
        }

        _vote(address(spell));
        _scheduleWaitAndCast(address(spell));
        assertTrue(spell.done(), "TestError/spell-not-done");

        for (uint256 i = 0; i < newReaders.length; i++) {
            assertEq(OsmAbstract(OSM).bud(newReaders[i]), 1);
        }
    }

    function testMedianReaders() public skipped { // add the `skipped` modifier to skip
        address median = chainLog.getAddress("PIP_MKR"); // PIP_MKR before spell
        address[1] memory newReaders = [
            addr.addr('PIP_MKR') // PIP_MKR after spell
        ];

        for (uint256 i = 0; i < newReaders.length; i++) {
            assertEq(MedianAbstract(median).bud(newReaders[i]), 0);
        }

        _vote(address(spell));
        _scheduleWaitAndCast(address(spell));
        assertTrue(spell.done(), "TestError/spell-not-done");

        for (uint256 i = 0; i < newReaders.length; i++) {
            assertEq(MedianAbstract(median).bud(newReaders[i]), 1);
        }
    }

    struct Authorization {
        bytes32 base;
        bytes32 ward;
    }

    function testNewAuthorizations() public skipped { // add the `skipped` modifier to skip
        Authorization[2] memory newAuthorizations = [
            Authorization({ base: "STUSDS", ward: "STUSDS_MOM" }),
            Authorization({ base: "STUSDS_RATE_SETTER", ward: "STUSDS_MOM" })
        ];

        for (uint256 i = 0; i < newAuthorizations.length; i++) {
            address base = addr.addr(newAuthorizations[i].base);
            address ward = addr.addr(newAuthorizations[i].ward);
            assertEq(WardsAbstract(base).wards(ward), 0, _concat("testNewAuthorizations/already-authorized-", newAuthorizations[i].base));
        }

        _vote(address(spell));
        _scheduleWaitAndCast(address(spell));
        assertTrue(spell.done(), "TestError/spell-not-done");

        for (uint256 i = 0; i < newAuthorizations.length; i++) {
            address base = addr.addr(newAuthorizations[i].base);
            address ward = addr.addr(newAuthorizations[i].ward);
            assertEq(WardsAbstract(base).wards(ward), 1, _concat("testNewAuthorizations/not-authorized-", newAuthorizations[i].base));
        }
    }

    function testVestDai() public skipped { // add the `skipped` modifier to skip
        // Provide human-readable names for timestamps
        uint256 OCT_01_2024 = 1727740800;
        uint256 JAN_31_2025 = 1738367999;

        // For each new stream, provide Stream object and initialize the array with the current number of new streams
        NewVestStream[] memory newStreams = new NewVestStream[](1);
        newStreams[0] = NewVestStream({
            id:  39,
            usr: wallets.addr("JANSKY"),
            bgn: OCT_01_2024,
            clf: OCT_01_2024,
            fin: JAN_31_2025,
            tau: 123 days - 1,
            mgr: address(0),
            res: 1,
            tot: 168_000 * WAD,
            rxd: 0 // Amount already claimed
        });

        // For each yanked stream, provide Stream object and initialize the array with the current number of yanked streams
        YankedVestStream[] memory yankedStreams = new YankedVestStream[](0);

        _checkVest(
            VestInst({vest: vestDai, gem: GemAbstract(address(dai)), name: "dai", isTransferrable: false}),
            newStreams,
            yankedStreams
        );
    }

    function testVestMkr() public skipped { // add the `skipped` modifier to skip
        // Provide human-readable names for timestamps
        uint256 OCT_01_2024 = 1727740800;
        uint256 JAN_31_2025 = 1738367999;

        // For each new stream, provide Stream object and initialize the array with the current number of new streams
        NewVestStream[] memory newStreams = new NewVestStream[](1);
        newStreams[0] = NewVestStream({
            id:  45,
            usr: wallets.addr("JANSKY"),
            bgn: OCT_01_2024,
            clf: OCT_01_2024,
            fin: JAN_31_2025,
            tau: 123 days - 1,
            mgr: address(0),
            res: 1,
            tot: 72 * WAD,
            rxd: 0 // Amount already claimed
        });

        // For each yanked stream, provide Stream object and initialize the array with the current number of yanked streams
        YankedVestStream[] memory yankedStreams = new YankedVestStream[](0);

        _checkVest(
            VestInst({vest: vestMkr, gem: GemAbstract(address(mkr)), name: "mkr", isTransferrable: true}),
            newStreams,
            yankedStreams
        );
    }

    function testVestUsds() public skipped { // add the `skipped` modifier to skip
        // Provide human-readable names for timestamps
        uint256 FEB_01_2025 = 1738368000;
        uint256 DEC_31_2025 = 1767225599;

        // For each new stream, provide Stream object and initialize the array with the current number of new streams
        NewVestStream[] memory newStreams = new NewVestStream[](3);
        newStreams[0] = NewVestStream({
            id:  1,
            usr: wallets.addr("VOTEWIZARD"),
            bgn: FEB_01_2025,
            clf: FEB_01_2025,
            fin: DEC_31_2025,
            tau: 334 days - 1,
            mgr: address(0),
            res: 1,
            tot: 462_000 * WAD,
            rxd: 0 // Amount already claimed
        });
        newStreams[1] = NewVestStream({
            id:  2,
            usr: wallets.addr("JANSKY"),
            bgn: FEB_01_2025,
            clf: FEB_01_2025,
            fin: DEC_31_2025,
            tau: 334 days - 1,
            mgr: address(0),
            res: 1,
            tot: 462_000 * WAD,
            rxd: 0 // Amount already claimed
        });
        newStreams[2] = NewVestStream({
            id:  3,
            usr: wallets.addr("ECOSYSTEM_FACILITATOR"),
            bgn: FEB_01_2025,
            clf: FEB_01_2025,
            fin: DEC_31_2025,
            tau: 334 days - 1,
            mgr: address(0),
            res: 1,
            tot: 462_000 * WAD,
            rxd: 0 // Amount already claimed
        });

        // For each yanked stream, provide Stream object and initialize the array with the current number of yanked streams
        YankedVestStream[] memory yankedStreams = new YankedVestStream[](0);

        _checkVest(
            VestInst({vest: vestUsds, gem: usds, name: "usds", isTransferrable: false}),
            newStreams,
            yankedStreams
        );
    }

    function testVestSky() public skipped { // add the `skipped` modifier to skip
        // Provide human-readable names for timestamps
        uint256 JAN_10_2027_14_01_47_UTC = 1799589707;

        uint256 spellCastTime = _getSpellCastTime();

        // Build expected new stream
        NewVestStream[] memory newStreams = new NewVestStream[](1);
        newStreams[0] = NewVestStream({
            id:  19,
            usr: addr.addr("REWARDS_DIST_LSSKY_SKY"),
            bgn: spellCastTime,
            clf: spellCastTime,
            fin: spellCastTime + 90 days,
            tau: 90 days,
            mgr: address(0),
            res: 1,
            tot: 104_897_852 * WAD,
            rxd: 0 // Amount already claimed
        });

        // For each yanked stream, provide Stream object and initialize the array with the current number of yanked streams
        YankedVestStream[] memory yankedStreams = new YankedVestStream[](1);
        yankedStreams[0] = YankedVestStream({
            id:  18,
            fin: JAN_10_2027_14_01_47_UTC,
            end: spellCastTime
        });

        _checkVest(
            VestInst({vest: vestSky, gem: sky, name: "sky", isTransferrable: true}),
            newStreams,
            yankedStreams
        );
    }

    function testVestSkyMint() public skipped { // add the `skipped` modifier to skip
        // Provide human-readable names for timestamps
        // uint256 DEC_01_2023 = 1701385200;

        uint256 spellCastTime = _getSpellCastTime();

        // For each new stream, provide Stream object and initialize the array with the current number of new streams
        NewVestStream[] memory newStreams = new NewVestStream[](1);
        newStreams[0] = NewVestStream({
            id:  2,
            usr: addr.addr("REWARDS_DIST_USDS_SKY"),
            bgn: spellCastTime,
            clf: spellCastTime,
            fin: spellCastTime + 15_724_800 seconds,
            tau: 15_724_800 seconds,
            mgr: address(0),
            res: 1,
            tot: 160_000_000 * WAD,
            rxd: 0 // Amount already claimed
        });

        // For each yanked stream, provide Stream object and initialize the array with the current number of yanked streams
        YankedVestStream[] memory yankedStreams = new YankedVestStream[](0);

        _checkVest(
            VestInst({vest: vestSkyMint, gem: sky, name: "skyMint", isTransferrable: false}),
            newStreams,
            yankedStreams
        );
    }

    function testVestSpk() public skipped { // add the `skipped` modifier to skip
        // Provide human-readable names for timestamps
        uint256 JUN_23_2027_14_00_23 = 1813759223;
        uint256 spellCastTime = _getSpellCastTime();

        // For each new stream, provide Stream object and initialize the array with the current number of new streams
        NewVestStream[] memory newStreams = new NewVestStream[](0);

        // For each yanked stream, provide Stream object and initialize the array with the current number of yanked streams
        YankedVestStream[] memory yankedStreams = new YankedVestStream[](1);

        yankedStreams[0] = YankedVestStream({
            id: 2,
            fin: JUN_23_2027_14_00_23,
            end: spellCastTime
        });

        _checkVest(
            VestInst({vest: vestSpk, gem: spk, name: "spk", isTransferrable: true}),
            newStreams,
            yankedStreams
        );
    }

    function testVestGrove() public skipped { // add the `skipped` modifier to skip
        uint256 spellCastTime = _getSpellCastTime();
        uint256 USDS_GROVE_VEST_TOTAL = 2_450_000_000 * WAD;
        uint256 USDS_GROVE_VEST_TAU   = 730 days;

        NewVestStream[] memory newStreams = new NewVestStream[](1);
        newStreams[0] = NewVestStream({
            id:  1,
            usr: addr.addr("REWARDS_DIST_USDS_GROVE"),
            bgn: spellCastTime - 7 days,
            clf: spellCastTime - 7 days,
            fin: spellCastTime - 7 days + USDS_GROVE_VEST_TAU,
            tau: USDS_GROVE_VEST_TAU,
            mgr: address(0),
            res: 1,
            tot: USDS_GROVE_VEST_TOTAL,
            rxd: (7 days * USDS_GROVE_VEST_TOTAL) / USDS_GROVE_VEST_TAU
        });

        YankedVestStream[] memory yankedStreams = new YankedVestStream[](0);

        _checkVest(
            VestInst({vest: vestGrove, gem: grove, name: "grove", isTransferrable: true}),
            newStreams,
            yankedStreams
        );
    }

    function testVestedRewardsDist() public skipped { // add the `skipped` modifier to skip
        uint256 expectedVestIdBefore = 18;
        uint256 expectedVestIdAfter = 19;

        address rewardsDist = addr.addr("REWARDS_DIST_LSSKY_SKY");
        address stakingRewards = addr.addr("REWARDS_LSSKY_SKY");
        VestAbstract vest = VestAbstract(addr.addr("MCD_VEST_SKY_TREASURY"));

        uint256 vestIdBefore = VestedRewardsDistributionLike(rewardsDist).vestId();
        assertEq(vestIdBefore, expectedVestIdBefore, "TestError/rewards-dist-lssky-sky-invalid-vest-id-before");

        uint256 unpaidAmount = vest.unpaid(expectedVestIdBefore);
        assertTrue(unpaidAmount > 0, "TestError/rewards-dist-lssky-sky-unpaid-zero-early");

        _checkVestedRewardsDistributionRevertEdgeCase(rewardsDist);

        _vote(address(spell));
        _scheduleWaitAndCast(address(spell));
        assertTrue(spell.done(), "TestError/spell-not-done");

        unpaidAmount = vest.unpaid(expectedVestIdBefore);
        assertEq(unpaidAmount, 0, "TestError/rewards-dist-lssky-sky-unpaid-not-cleared");

        // Check newly set vestId if updated
        uint256 vestIdAfter = VestedRewardsDistributionLike(rewardsDist).vestId();
        assertEq(vestIdAfter, expectedVestIdAfter, "TestError/rewards-dist-lssky-sky-invalid-vest-id-after");

        assertEq(StakingRewardsLike(stakingRewards).lastUpdateTime(), block.timestamp, "TestError/rewards-lssky-sky-invalid-last-update-time");
    }

    struct Payee {
        address token;
        address addr;
        int256 amount;
    }

    struct PaymentAmounts {
        int256 dai;
        int256 mkr;
        int256 usds;
        int256 sky;
    }

    struct TreasuryAmounts {
        int256 mkr;
        int256 sky;
    }

    function testPayments() public skipped { // add the `skipped` modifier to skip
        // Note: set to true when there are additional DAI/USDS operations (e.g. surplus buffer sweeps, SubDAO draw-downs) besides direct transfers
        bool ignoreTotalSupplyDaiUsds = false;
        bool ignoreTotalSupplyMkrSky = true;

        // For each payment, create a Payee object with:
        //    the address of the transferred token,
        //    the destination address,
        //    the amount to be paid
        // Initialize the array with the number of payees
        Payee[8] memory payees = [
            Payee(address(usds), addr.addr("SPARK_SUBPROXY"),                 4_188_099 ether), // Note: ether is only a keyword helper
            Payee(address(usds), addr.addr("GROVE_SUBPROXY"),                 2_170_826 ether), // Note: ether is only a keyword helper
            Payee(address(usds), addr.addr("KEEL_SUBPROXY"),                     34_034 ether), // Note: ether is only a keyword helper
            Payee(address(usds), addr.addr("OBEX_SUBPROXY"),                    205_907 ether), // Note: ether is only a keyword helper
            Payee(address(usds), addr.addr("SKYBASE_SUBPROXY"),                 145_439 ether), // Note: ether is only a keyword helper
            Payee(address(usds), addr.addr("OSERO_SUBPROXY"),                    42_396 ether), // Note: ether is only a keyword helper
            Payee(address(usds), wallets.addr("DEMAND_SIDE_BUFFER_MULTISIG"),  1_000_000 ether), // Note: ether is only a keyword helper
            Payee(address(usds), wallets.addr("CORE_COUNCIL_BUDGET_MULTISIG"), 3_720_082 ether)  // Note: ether is only a keyword helper
        ];

        // Fill the total values from exec sheet
        PaymentAmounts memory expectedTotalPayments = PaymentAmounts({
            dai:           0  ether, // Note: ether is only a keyword helper
            mkr:           0  ether, // Note: ether is only a keyword helper
            usds: 11_506_783  ether, // Note: ether is only a keyword helper
            sky:           0  ether  // Note: ether is only a keyword helper
        });

        // Fill the total values based on the source for the transfers above
        TreasuryAmounts memory expectedTreasuryBalancesDiff = TreasuryAmounts({
            mkr: 0 ether, // Note: ether is only a keyword helper
            sky: 0 ether  // Note: ether is only a keyword helper
        });

        // Vote, schedule and warp, but not yet cast (to get correct surplus balance)
        _vote(address(spell));
        spell.schedule();
        vm.warp(spell.nextCastTime());
        pot.drip();

        // Calculate and save previous balances
        uint256 previousSurplusBalance = vat.sin(address(vow));
        TreasuryAmounts memory previousTreasuryBalances = TreasuryAmounts({
            mkr: int256(mkr.balanceOf(pauseProxy)),
            sky: int256(sky.balanceOf(pauseProxy))
        });
        PaymentAmounts memory previousTotalSupply = PaymentAmounts({
            dai: int256(dai.totalSupply()),
            mkr: int256(mkr.totalSupply()),
            usds: int256(usds.totalSupply()),
            sky: int256(sky.totalSupply())
        });
        PaymentAmounts memory calculatedTotalPayments;
        PaymentAmounts[] memory previousPayeeBalances = new PaymentAmounts[](payees.length);

        for (uint256 i = 0; i < payees.length; i++) {
            if (payees[i].token == address(dai)) {
                calculatedTotalPayments.dai += payees[i].amount;
            } else if (payees[i].token == address(mkr)) {
                calculatedTotalPayments.mkr += payees[i].amount;
            } else if (payees[i].token == address(usds)) {
                calculatedTotalPayments.usds += payees[i].amount;
            } else if (payees[i].token == address(sky)) {
                calculatedTotalPayments.sky += payees[i].amount;
            } else {
                revert('TestPayments/unexpected-payee-token');
            }
            previousPayeeBalances[i] = PaymentAmounts({
                dai: int256(dai.balanceOf(payees[i].addr)),
                mkr: int256(mkr.balanceOf(payees[i].addr)),
                usds: int256(usds.balanceOf(payees[i].addr)),
                sky: int256(sky.balanceOf(payees[i].addr))
            });
        }

        assertEq(
            calculatedTotalPayments.dai,
            expectedTotalPayments.dai,
            "TestPayments/calculated-vs-expected-dai-total-mismatch"
        );
        assertEq(
            calculatedTotalPayments.usds,
            expectedTotalPayments.usds,
            "TestPayments/calculated-vs-expected-usds-total-mismatch"
        );
        assertEq(
            calculatedTotalPayments.mkr,
            expectedTotalPayments.mkr,
            "TestPayments/calculated-vs-expected-mkr-total-mismatch"
        );
        assertEq(
            calculatedTotalPayments.sky,
            expectedTotalPayments.sky,
            "TestPayments/calculated-vs-expected-sky-total-mismatch"
        );

        // Cast spell
        spell.cast();
        assertTrue(spell.done(), "TestPayments/spell-not-done");

        // Check calculated vs actual totals
        PaymentAmounts memory totalSupplyDiff = PaymentAmounts({
            dai:  int256(dai.totalSupply())  - previousTotalSupply.dai,
            mkr:  int256(mkr.totalSupply())  - previousTotalSupply.mkr,
            usds: int256(usds.totalSupply()) - previousTotalSupply.usds,
            sky:  int256(sky.totalSupply())  - previousTotalSupply.sky
        });

        if (ignoreTotalSupplyDaiUsds == false) {
            // Assume USDS or Dai payments are made from the surplus buffer, meaning new ERC-20 tokens are emitted
            assertEq(
                totalSupplyDiff.dai + totalSupplyDiff.usds,
                calculatedTotalPayments.dai + calculatedTotalPayments.usds,
                "TestPayments/invalid-dai-usds-total"
            );
            // Check that dai/usds transfers modify surplus buffer
            assertEq(vat.sin(address(vow)) - previousSurplusBalance, uint256(calculatedTotalPayments.dai + calculatedTotalPayments.usds) * RAY);
        }

        TreasuryAmounts memory treasuryBalancesDiff = TreasuryAmounts({
            mkr: int256(mkr.balanceOf(pauseProxy)) - previousTreasuryBalances.mkr,
            sky: int256(sky.balanceOf(pauseProxy)) - previousTreasuryBalances.sky
        });
        if (ignoreTotalSupplyMkrSky == false) {
            assertEq(
                expectedTreasuryBalancesDiff.mkr,
                treasuryBalancesDiff.mkr,
                "TestPayments/actual-vs-expected-mkr-treasury-mismatch"
            );

            assertEq(
                expectedTreasuryBalancesDiff.sky,
                treasuryBalancesDiff.sky,
                "TestPayments/actual-vs-expected-sky-treasury-mismatch"
            );
            // Sky or MKR payments might come from token emission or from the treasury
            assertEq(
                (totalSupplyDiff.mkr - treasuryBalancesDiff.mkr) * int256(afterSpell.sky_mkr_rate)
                    + totalSupplyDiff.sky - treasuryBalancesDiff.sky,
                calculatedTotalPayments.mkr * int256(afterSpell.sky_mkr_rate)
                    + calculatedTotalPayments.sky,
                "TestPayments/invalid-mkr-sky-total"
            );
        }

        // Check that payees received their payments
        for (uint256 i = 0; i < payees.length; i++) {
            if (payees[i].token == address(dai)) {
                assertEq(
                    int256(dai.balanceOf(payees[i].addr)),
                    previousPayeeBalances[i].dai + payees[i].amount,
                    "TestPayments/invalid-payee-dai-balance"
                );
            } else if (payees[i].token == address(mkr)) {
                assertEq(
                    int256(mkr.balanceOf(payees[i].addr)),
                    previousPayeeBalances[i].mkr + payees[i].amount,
                    "TestPayments/invalid-payee-mkr-balance"
                );
            } else if (payees[i].token == address(usds)) {
                assertEq(
                    int256(usds.balanceOf(payees[i].addr)),
                    previousPayeeBalances[i].usds + payees[i].amount,
                    "TestPayments/invalid-payee-usds-balance"
                );
            } else if (payees[i].token == address(sky)) {
                assertEq(
                    int256(sky.balanceOf(payees[i].addr)),
                    previousPayeeBalances[i].sky + payees[i].amount,
                    "TestPayments/invalid-payee-sky-balance"
                );
            } else {
                revert('TestPayments/unexpected-payee-token');
            }
        }
    }

    function testNewCronJobs() public skipped { // add the `skipped` modifier to skip
        SequencerLike seq = SequencerLike(addr.addr("CRON_SEQUENCER"));
        address[1] memory newJobs = [
            addr.addr("CRON_STARGUARD_JOB")
        ];

        for (uint256 i = 0; i < newJobs.length; i++) {
            assertFalse(seq.hasJob(newJobs[i]), "TestError/cron-job-already-in-sequencer");
        }

        _vote(address(spell));
        _scheduleWaitAndCast(address(spell));
        assertTrue(spell.done(), "TestError/spell-not-done");

        for (uint256 i = 0; i < newJobs.length; i++) {
            assertTrue(seq.hasJob(newJobs[i]), "TestError/cron-job-not-added-to-sequencer");
        }
    }

    function testBaseGovRelay() public skipped { // add the `skipped` modifier to skip
        _setupRootDomain();
        baseDomain = new OptimismDomain(config, getRelativeChain("base"), rootDomain);
        _testOpL2GovernanceRelay(
            "base",
            baseDomain,
            addr.addr("BASE_GOV_RELAY"),
            base.addr("L2_GOV_RELAY"),
            base.addr("L2_MESSENGER")
        );
    }

    function testOptimismGovRelay() public skipped { // add the `skipped` modifier to skip
        _setupL2Domains();
        _testOpL2GovernanceRelay(
            "optimism",
            optimismDomain,
            addr.addr("OPTIMISM_GOV_RELAY"),
            optimism.addr("L2_OPTIMISM_GOV_RELAY"),
            optimism.addr("L2_OPTIMISM_MESSENGER")
        );
    }

    function testUnichainGovRelay() public skipped { // add the `skipped` modifier to skip
        _setupL2Domains();
        _testOpL2GovernanceRelay(
            "unichain",
            unichainDomain,
            addr.addr("UNICHAIN_GOV_RELAY"),
            unichain.addr("L2_UNICHAIN_GOV_RELAY"),
            unichain.addr("L2_UNICHAIN_MESSENGER")
        );
    }

    function testArbitrumGovRelay() public skipped { // add the `skipped` modifier to skip
        _setupL2Domains();
        _testArbitrumL2GovernanceRelay(
            "arbitrum",
            addr.addr("ARBITRUM_GOV_RELAY"),
            arbitrum.addr("L2_GOV_RELAY")
        );
    }

    function testL2OptimismSpell() public skipped { // TODO: check if this test can be removed for good.
        address l2TeleportGateway = BridgeLike(
            chainLog.getAddress("OPTIMISM_TELEPORT_BRIDGE")
        ).l2TeleportGateway();

        _setupRootDomain();

        optimismDomain = new OptimismDomain(config, getRelativeChain("optimism"), rootDomain);
        optimismDomain.selectFork();

        // Check that the L2 Optimism Spell is there and configured
        L2Spell optimismSpell = L2Spell(0x9495632F53Cc16324d2FcFCdD4EB59fb88dDab12);

        L2Gateway optimismGateway = L2Gateway(optimismSpell.gateway());
        assertEq(address(optimismGateway), l2TeleportGateway, "l2-optimism-wrong-gateway");

        bytes32 optDstDomain = optimismSpell.dstDomain();
        assertEq(optDstDomain, bytes32("ETH-MAIN-A"), "l2-optimism-wrong-dst-domain");

        // Validate pre-spell optimism state
        assertEq(optimismGateway.validDomains(optDstDomain), 1, "l2-optimism-invalid-dst-domain");
        // Cast the L1 Spell
        rootDomain.selectFork();

        _vote(address(spell));
        _scheduleWaitAndCast(address(spell));
        assertTrue(spell.done(), "TestError/spell-not-done");

        // switch to Optimism domain and relay the spell from L1
        // the `true` keeps us on Optimism rather than `rootDomain.selectFork()
        optimismDomain.relayFromHost(true);

        // Validate post-spell state
        assertEq(optimismGateway.validDomains(optDstDomain), 0, "l2-optimism-invalid-dst-domain");
    }

    function testL2ArbitrumSpell() public skipped { // TODO: check if this test can be removed for good.
        // Ensure the Arbitrum Gov Relay has some ETH to pay for the Arbitrum spell
        assertGt(chainLog.getAddress("ARBITRUM_GOV_RELAY").balance, 0);

        address l2TeleportGateway = BridgeLike(
            chainLog.getAddress("ARBITRUM_TELEPORT_BRIDGE")
        ).l2TeleportGateway();

        _setupRootDomain();

        arbitrumDomain = new ArbitrumDomain(config, getRelativeChain("arbitrum_one"), rootDomain);
        arbitrumDomain.selectFork();

        // Check that the L2 Arbitrum Spell is there and configured
        L2Spell arbitrumSpell = L2Spell(0x852CCBB823D73b3e35f68AD6b14e29B02360FD3d);

        L2Gateway arbitrumGateway = L2Gateway(arbitrumSpell.gateway());
        assertEq(address(arbitrumGateway), l2TeleportGateway, "l2-arbitrum-wrong-gateway");

        bytes32 arbDstDomain = arbitrumSpell.dstDomain();
        assertEq(arbDstDomain, bytes32("ETH-MAIN-A"), "l2-arbitrum-wrong-dst-domain");

        // Validate pre-spell arbitrum state
        assertEq(arbitrumGateway.validDomains(arbDstDomain), 1, "l2-arbitrum-invalid-dst-domain");

        // Cast the L1 Spell
        rootDomain.selectFork();

        _vote(address(spell));
        _scheduleWaitAndCast(address(spell));
        assertTrue(spell.done(), "TestError/spell-not-done");

        // switch to Arbitrum domain and relay the spell from L1
        // the `true` keeps us on Arbitrum rather than `rootDomain.selectFork()
        arbitrumDomain.relayFromHost(true);

        // Validate post-spell state
        assertEq(arbitrumGateway.validDomains(arbDstDomain), 0, "l2-arbitrum-invalid-dst-domain");
    }

    function testOffboardings() public skipped { // add the `skipped` modifier to skip
        uint256 Art;
        (Art,,,,) = vat.ilks("USDC-A");
        assertGt(Art, 0);
        (Art,,,,) = vat.ilks("PAXUSD-A");
        assertGt(Art, 0);
        (Art,,,,) = vat.ilks("GUSD-A");
        assertGt(Art, 0);

        _vote(address(spell));
        _scheduleWaitAndCast(address(spell));
        assertTrue(spell.done(), "TestError/spell-not-done");

        DssCdpManagerAbstract cdpManager = DssCdpManagerAbstract(addr.addr("CDP_MANAGER"));

        dog.bark("USDC-A", cdpManager.urns(14981), address(0));
        dog.bark("USDC-A", 0x936d9045E7407aBE8acdBaF34EAe4023B44cEfE2, address(0));
        dog.bark("USDC-A", cdpManager.urns(10791), address(0));
        dog.bark("USDC-A", cdpManager.urns(9529), address(0));
        dog.bark("USDC-A", cdpManager.urns(7062), address(0));
        dog.bark("USDC-A", cdpManager.urns(13008), address(0));
        dog.bark("USDC-A", cdpManager.urns(18152), address(0));
        dog.bark("USDC-A", cdpManager.urns(15504), address(0));
        dog.bark("USDC-A", cdpManager.urns(17116), address(0));
        dog.bark("USDC-A", cdpManager.urns(20087), address(0));
        dog.bark("USDC-A", cdpManager.urns(21551), address(0));
        dog.bark("USDC-A", cdpManager.urns(12964), address(0));
        dog.bark("USDC-A", cdpManager.urns(7361), address(0));
        dog.bark("USDC-A", cdpManager.urns(12588), address(0));
        dog.bark("USDC-A", cdpManager.urns(13641), address(0));
        dog.bark("USDC-A", cdpManager.urns(18786), address(0));
        dog.bark("USDC-A", cdpManager.urns(14676), address(0));
        dog.bark("USDC-A", cdpManager.urns(20189), address(0));
        dog.bark("USDC-A", cdpManager.urns(15149), address(0));
        dog.bark("USDC-A", cdpManager.urns(7976), address(0));
        dog.bark("USDC-A", cdpManager.urns(16639), address(0));
        dog.bark("USDC-A", cdpManager.urns(8724), address(0));
        dog.bark("USDC-A", cdpManager.urns(7170), address(0));
        dog.bark("USDC-A", cdpManager.urns(7337), address(0));
        dog.bark("USDC-A", cdpManager.urns(14142), address(0));
        dog.bark("USDC-A", cdpManager.urns(12753), address(0));
        dog.bark("USDC-A", cdpManager.urns(9579), address(0));
        dog.bark("USDC-A", cdpManager.urns(14628), address(0));
        dog.bark("USDC-A", cdpManager.urns(15288), address(0));
        dog.bark("USDC-A", cdpManager.urns(16139), address(0));
        dog.bark("USDC-A", cdpManager.urns(12287), address(0));
        dog.bark("USDC-A", cdpManager.urns(11908), address(0));
        dog.bark("USDC-A", cdpManager.urns(8829), address(0));
        dog.bark("USDC-A", cdpManager.urns(7925), address(0));
        dog.bark("USDC-A", cdpManager.urns(10430), address(0));
        dog.bark("USDC-A", cdpManager.urns(11122), address(0));
        dog.bark("USDC-A", cdpManager.urns(12663), address(0));
        dog.bark("USDC-A", cdpManager.urns(9027), address(0));
        dog.bark("USDC-A", cdpManager.urns(8006), address(0));
        dog.bark("USDC-A", cdpManager.urns(12693), address(0));
        dog.bark("USDC-A", cdpManager.urns(7079), address(0));
        dog.bark("USDC-A", cdpManager.urns(12220), address(0));
        dog.bark("USDC-A", cdpManager.urns(8636), address(0));
        dog.bark("USDC-A", cdpManager.urns(8643), address(0));
        dog.bark("USDC-A", cdpManager.urns(6992), address(0));
        dog.bark("USDC-A", cdpManager.urns(7083), address(0));
        dog.bark("USDC-A", cdpManager.urns(7102), address(0));
        dog.bark("USDC-A", cdpManager.urns(7124), address(0));
        dog.bark("USDC-A", cdpManager.urns(7328), address(0));
        dog.bark("USDC-A", cdpManager.urns(8053), address(0));
        dog.bark("USDC-A", cdpManager.urns(12246), address(0));
        dog.bark("USDC-A", cdpManager.urns(7829), address(0));
        dog.bark("USDC-A", cdpManager.urns(8486), address(0));
        dog.bark("USDC-A", cdpManager.urns(8677), address(0));
        dog.bark("USDC-A", cdpManager.urns(8700), address(0));
        dog.bark("USDC-A", cdpManager.urns(9139), address(0));
        dog.bark("USDC-A", cdpManager.urns(9240), address(0));
        dog.bark("USDC-A", cdpManager.urns(9250), address(0));
        dog.bark("USDC-A", cdpManager.urns(9144), address(0));
        dog.bark("USDC-A", cdpManager.urns(9568), address(0));
        dog.bark("USDC-A", cdpManager.urns(10773), address(0));
        dog.bark("USDC-A", cdpManager.urns(11404), address(0));
        dog.bark("USDC-A", cdpManager.urns(11609), address(0));
        dog.bark("USDC-A", cdpManager.urns(11856), address(0));
        dog.bark("USDC-A", cdpManager.urns(12355), address(0));
        dog.bark("USDC-A", cdpManager.urns(12778), address(0));
        dog.bark("USDC-A", cdpManager.urns(12632), address(0));
        dog.bark("USDC-A", cdpManager.urns(12747), address(0));
        dog.bark("USDC-A", cdpManager.urns(12679), address(0));

        dog.bark("PAXUSD-A", cdpManager.urns(14896), address(0));

        vm.store(
            address(dog),
            bytes32(uint256(keccak256(abi.encode(bytes32("GUSD-A"), uint256(1)))) + 2),
            bytes32(type(uint256).max)
        ); // Remove GUSD-A hole limit to reach the objective of the testing 0 debt after all barks
        dog.bark("GUSD-A", cdpManager.urns(24382), address(0));
        dog.bark("GUSD-A", cdpManager.urns(23939), address(0));
        dog.bark("GUSD-A", cdpManager.urns(25398), address(0));

        (Art,,,,) = vat.ilks("USDC-A");
        assertEq(Art, 0, "USDC-A Art is not 0");
        (Art,,,,) = vat.ilks("PAXUSD-A");
        assertEq(Art, 0, "PAXUSD-A Art is not 0");
        (Art,,,,) = vat.ilks("GUSD-A");
        assertEq(Art, 0, "GUSD-A Art is not 0");
    }

    function testDaoResolutions() public view { // replace `view` with the `skipped` modifier to skip
        // For each resolution, add IPFS hash as item to the resolutions array
        // Initialize the array with the number of resolutions
        string[2] memory resolutions = [
            "bafkreidxmwchm5ri7obcsjnvtppr5ghhbi6e5p7nxmxjfdn6kkk7xjivgy",
            "bafkreianvb4nd5wohxnhfu23fhnrrekgoozcexvkkdac25pazc27o2ugpe"
        ];

        string memory comma_separated_resolutions = "";
        for (uint256 i = 0; i < resolutions.length; i++) {
            comma_separated_resolutions = string.concat(comma_separated_resolutions, resolutions[i]);
            if (i + 1 < resolutions.length) {
                comma_separated_resolutions = string.concat(comma_separated_resolutions, ",");
            }
        }

        assertEq(SpellActionLike(spell.action()).dao_resolutions(), comma_separated_resolutions, "dao_resolutions/invalid-format");
    }

    struct AllocatorPayment {
        address vault;
        uint256 wad;
    }

    struct MscIlkValues {
        uint256 urnArt;
        uint256 ilkArt;
    }

    function _testExpectedMscValues(AllocatorPayment[] memory payments, MscIlkValues[] memory expectedValues, uint256 expectedDaiVow) internal view {
        for(uint256 i = 0; i < payments.length; i++) {
            bytes32 ilk = AllocatorVaultLike(payments[i].vault).ilk();
            (, uint256 urnArt) = vat.urns(ilk, address(payments[i].vault));
            (uint256 ilkArt,,,,) = vat.ilks(ilk);

            assertEq(urnArt, expectedValues[i].urnArt, "MSC/invalid-urn-art");
            assertEq(ilkArt, expectedValues[i].ilkArt, "MSC/invalid-ilk-art");
        }

        uint256 daiVow = vat.dai(address(vow));

        assertEq(daiVow, expectedDaiVow, "MSC/invalid-dai-value");
    }

    function testMonthlySettlementCycleInflows() public skipped { // add the `skipped` modifier to skip
        AllocatorPayment[] memory payments = new AllocatorPayment[](4);
        payments[0] = AllocatorPayment(addr.addr("ALLOCATOR_SPARK_A_VAULT"), 14_048_690 * WAD);
        payments[1] = AllocatorPayment(addr.addr("ALLOCATOR_BLOOM_A_VAULT"),  8_866_792 * WAD);
        payments[2] = AllocatorPayment(addr.addr("ALLOCATOR_OBEX_A_VAULT"),   1_463_217 * WAD);
        payments[3] = AllocatorPayment(addr.addr("ALLOCATOR_PRYSM_A_VAULT"),     15_812 * WAD);
        uint256 expectedTotalAmount = 24_394_511 * WAD;

        MscIlkValues[] memory expectedValues = new MscIlkValues[](payments.length);
        uint256 totalDtab = 0;
        uint256 totalPayments = 0;

        _vote(address(spell));
        spell.schedule();
        vm.warp(spell.nextCastTime());

        uint256 before = vm.snapshotState();

        for(uint256 i = 0; i < payments.length; i++) {
            bytes32 ilk = AllocatorVaultLike(payments[i].vault).ilk();
            (, uint256 urnArt) = vat.urns(ilk, address(payments[i].vault));
            (uint256 ilkArt,,,,) = vat.ilks(ilk);

            uint256 rate = jug.drip(ilk);
            uint256 dart = payments[i].wad > 0 ? ((payments[i].wad * RAY - 1) / rate) + 1 : 0;

            totalPayments += payments[i].wad;
            totalDtab += dart * rate;
            expectedValues[i] = MscIlkValues(urnArt + dart, ilkArt + dart);
        }
        assertEq(totalPayments, expectedTotalAmount, "MSC/invalid-total-amount");

        // Include the core vault fees credited to the Vow during this cast.
        bytes32[5] memory ilks = [bytes32("ETH-A"), "ETH-B", "ETH-C", "WSTETH-A", "WSTETH-B"];
        for (uint256 i = 0; i < ilks.length; i++) {
            jug.drip(ilks[i]);
        }
        uint256 expectedDaiVow = vat.dai(address(vow)) + totalDtab;

        spell.cast();
        assertTrue(spell.done(), "TestError/spell-not-done");

        // Test with MCD_JUG.drip() having been called in the same block
        _testExpectedMscValues(payments, expectedValues, expectedDaiVow);

        vm.revertToStateAndDelete(before);

        spell.cast();
        assertTrue(spell.done(), "TestError/spell-not-done");

        // Test without prior MCD_JUG.drip()
        _testExpectedMscValues(payments, expectedValues, expectedDaiVow);
    }

    struct PrimeAgentSpell {
        bytes32 starGuardKey;
        address addr;
        bytes32 codehash;
        bool directExecutionEnabled;
    }

    function testPrimeAgentSpellExecutions() public { // add the `skipped` modifier to skip
        PrimeAgentSpell[3] memory primeAgentSpells = [
            PrimeAgentSpell({
                // Insert Prime Agent StarGuards Chainlog key
                starGuardKey: "TEST_HALO_STARGUARD",
                // Insert Prime Agent spell address
                addr: 0x55Bfa6B09875F79Be68FFaDd3135ec4C8eB1C4f4,
                // Insert Prime Agent spell codehash
                codehash: 0xa0e4500b3667f19ac759f7d9006c6ba21a4d87f6a5a120fb70cddff0f55bc5cb,
                // Set to true if the Prime Agent spell is executed directly from core spell
                directExecutionEnabled: false
            }),
            PrimeAgentSpell({
                // Insert Prime Agent StarGuards Chainlog key
                starGuardKey: "SPARK_STARGUARD",
                // Insert Prime Agent spell address
                addr: 0x369179a14F5911DFD5EA84893D39b3BD66dC6e64,
                // Insert Prime Agent spell codehash
                codehash: 0xa79fa12f9c40f212c2e23ae31a045041e22babea4520f92a234c845ee53af6f7,
                // Set to true if the Prime Agent spell is executed directly from core spell
                directExecutionEnabled: false
            }),
            PrimeAgentSpell({
                // Insert Prime Agent StarGuards Chainlog key
                starGuardKey: "OSERO_STARGUARD",
                // Insert Prime Agent spell address
                addr: 0x23746C0C71a05428a59f4EF05dd45671E1f46d06,
                // Insert Prime Agent spell codehash
                codehash: 0x343a3665092e8d32e9b73a7bd1b5f497c7547c4adc6f77152f09ae1129cb304b,
                // Set to true if the Prime Agent spell is executed directly from core spell
                directExecutionEnabled: false
            })
        ];

        for (uint256 i = 0; i < primeAgentSpells.length; i++) {
            _testStarGuardExecution({
                starGuardKey: primeAgentSpells[i].starGuardKey,
                primeAgentSpell: primeAgentSpells[i].addr,
                primeAgentSpellHash: primeAgentSpells[i].codehash,
                directExecutionEnabled: primeAgentSpells[i].directExecutionEnabled
            });
        }
    }

    struct StarguardValues {
        address starGuard;
        address subProxy;
    }

    function testStarGuardInitialization() public skipped { // add the `skipped` modifier to skip
        StarguardValues[1] memory initializedStarGuards = [
            StarguardValues({
                starGuard: addr.addr("TEST_HALO_STARGUARD"), // Insert StarGuard address
                subProxy: addr.addr("TEST_HALO_SUBPROXY")    // Insert SubProxy address
            })
        ];

        for (uint256 i = 0; i < initializedStarGuards.length; i++) {
            address starGuard = initializedStarGuards[i].starGuard;
            address subProxy = initializedStarGuards[i].subProxy;

            _testStarGuardInitialization(starGuard, subProxy);
        }
    }

    // SPELL-SPECIFIC TESTS GO BELOW

    function testTransferUSDSFromGroveSubProxy() public {
        address groveSubProxy   = addr.addr("GROVE_SUBPROXY");
        address groveFoundation = wallets.addr("GROVE_FOUNDATION");

        uint256 amount = 5_000_000 * WAD;

        uint256 groveBefore           = usds.balanceOf(groveSubProxy);
        uint256 groveFoundationBefore = usds.balanceOf(groveFoundation);

        // Check source balance
        assertGe(groveBefore, amount, "TestError/insufficient-grove-usds");

        // Execute spell
        _vote(address(spell));
        _scheduleWaitAndCast(address(spell));
        assertTrue(spell.done(), "TestError/spell-not-done");

        // Check balance changes
        assertEq(usds.balanceOf(groveSubProxy), groveBefore - amount, "TestError/grove-usds-balance");
        assertEq(usds.balanceOf(groveFoundation), groveFoundationBefore + amount, "TestError/grove-foundation-usds-balance");
    }

    function testWhitelistFacetsOnPauBeacon() public {
        IEnumerableIntegrations beacon = IEnumerableIntegrations(addr.addr("PAU_BEACON"));
        address nfatPrimeFacet         = 0x74d139d6e730F29D62F2Acc6A3b59dF2f2d6D9A8;
        address nfatHaloFacet          = 0xFB0b4Ff6507d57a0ac7BD10b53C1F2De827F87C1;
        address swapAssetFacet         = 0x68A6f3b1d189d00A226A8C710B45a4bb93A74B79;

        IEnumerableIntegrations.Integration memory expectedPrime = BeaconConfig.buildNFATPrimeIntegration(nfatPrimeFacet);
        IEnumerableIntegrations.Integration memory expectedHalo  = BeaconConfig.buildNFATHaloIntegration(nfatHaloFacet);
        IEnumerableIntegrations.Integration memory expectedSwap  = BeaconConfig.buildSwapAssetIntegration(swapAssetFacet);
        assertEq(expectedPrime.id, "NFAT_PRIME_FACET", "TestError/unexpected-nfat-prime-id");
        assertEq(expectedHalo.id,  "NFAT_HALO_FACET",  "TestError/unexpected-nfat-halo-id");
        assertEq(expectedSwap.id,  "SWAP_ASSET_FACET", "TestError/unexpected-swap-asset-id");
        assertEq(expectedPrime.config.wires.length, 7,  "TestError/unexpected-nfat-prime-wires-count");
        assertEq(expectedHalo.config.wires.length,  12, "TestError/unexpected-nfat-halo-wires-count");
        assertEq(expectedSwap.config.wires.length,  5,  "TestError/unexpected-swap-asset-wires-count");

        // Check integrations are not registered before the spell
        assertEq(beacon.getConfig(expectedPrime.id).facet, address(0), "TestError/nfat-prime-already-set");
        assertEq(beacon.getConfig(expectedHalo.id).facet,  address(0), "TestError/nfat-halo-already-set");
        assertEq(beacon.getConfig(expectedSwap.id).facet,  address(0), "TestError/swap-asset-already-set");
        IEnumerableIntegrations.Integration[] memory integrationsBefore = beacon.integrations();

        // Check none of the new call selectors is already routed (no selector collisions)
        _checkBeaconSelectorsNotDispatched(address(beacon), expectedPrime.config);
        _checkBeaconSelectorsNotDispatched(address(beacon), expectedHalo.config);
        _checkBeaconSelectorsNotDispatched(address(beacon), expectedSwap.config);

        // Execute spell
        _vote(address(spell));
        _scheduleWaitAndCast(address(spell));
        assertTrue(spell.done(), "TestError/spell-not-done");

        // Check new integrations match the audited BeaconConfig builders
        assertEq(abi.encode(beacon.getConfig(expectedPrime.id)), abi.encode(expectedPrime.config), "TestError/nfat-prime-config");
        assertEq(abi.encode(beacon.getConfig(expectedHalo.id)),  abi.encode(expectedHalo.config),  "TestError/nfat-halo-config");
        assertEq(abi.encode(beacon.getConfig(expectedSwap.id)),  abi.encode(expectedSwap.config),  "TestError/swap-asset-config");

        // Check selector routing of the new integrations
        _checkBeaconDispatches(address(beacon), _toBeaconTestConfig(expectedPrime.config));
        _checkBeaconDispatches(address(beacon), _toBeaconTestConfig(expectedHalo.config));
        _checkBeaconDispatches(address(beacon), _toBeaconTestConfig(expectedSwap.config));

        // Check only the three integrations are added and existing ones, including their selector routing, are unchanged
        assertEq(beacon.integrations().length, integrationsBefore.length + 3, "TestError/unexpected-integrations-count");
        for (uint256 i = 0; i < integrationsBefore.length; i++) {
            assertEq(
                abi.encode(beacon.getConfig(integrationsBefore[i].id)),
                abi.encode(integrationsBefore[i].config),
                "TestError/existing-integration-changed"
            );
            _checkBeaconDispatches(address(beacon), _toBeaconTestConfig(integrationsBefore[i].config));
        }
    }

    struct SparkSllPauInitRateLimit {
        bytes32 key;
        uint256 maxAmount;
        uint256 slope;
    }

    function _sparkSllPauInitRateLimits() internal pure returns (SparkSllPauInitRateLimit[2] memory) {
        return [
            // USDS -> USDT
            SparkSllPauInitRateLimit({
                key:       0x5f00748b7c4ab712176d8c8fd5aa13827a010c43b3c624cfa4caf56fc588b39e,
                maxAmount: 10_000_000 * WAD,
                slope:     2_314_814_814_814_814_814_814 // Note: 200_000_000 USDS / 1 days
            }),
            // USDT -> USDS
            SparkSllPauInitRateLimit({
                key:       0xc2c667eed28a94ce69475599aa8145917a447a9c6259b084a78e763dc090c294,
                maxAmount: 10_000_000 * 10 ** 6,
                slope:     2_314_814_814 // Note: 200_000_000 USDT / 1 days
            })
        ];
    }

    function testSparkSllPauCBeamActivation() public {
        PASBeamStateTestLike beamState  = PASBeamStateTestLike(addr.addr("PAS_STATE"));
        address              rateLimits = addr.addr("SPARK_SLL_PAU_RATE_LIMITS");
        address              controller = addr.addr("SPARK_SLL_PAU_CONTROLLER");
        address              cBeam      = wallets.addr("SPARK_PAS_CBEAM");

        // Calldata from the technical scope: removeIntegrations(["SWAP_ASSET_FACET"])
        bytes32 removeSwapAssetKey = keccak256(
            hex"339a441f00000000000000000000000000000000000000000000000000000000000000200000000000000000000000000000000000000000000000000000000000000001535741505f41535345545f464143455400000000000000000000000000000000"
        );
        {
            bytes32[] memory ids = new bytes32[](1);
            ids[0] = "SWAP_ASSET_FACET";
            assertEq(keccak256(abi.encodeCall(PauControllerTestLike.removeIntegrations, (ids))), removeSwapAssetKey, "TestError/spark-sll-pau-unexpected-calldata");
        }

        // Check the RateLimits belong to the Controller
        assertEq(PauControllerTestLike(controller).rateLimits(), rateLimits, "TestError/spark-sll-pau-rate-limits-mismatch");

        SparkSllPauInitRateLimit[2] memory initRateLimits = _sparkSllPauInitRateLimits();

        // Check the initial rate limit keys are the SLL swap initiate keys towards the Ethereum spUSDT DPAU
        {
            SwapAssetFacetTestLike swapAssetFacet = SwapAssetFacetTestLike(0x68A6f3b1d189d00A226A8C710B45a4bb93A74B79);
            address spUsdtPauController = 0x7AF1b9f9c505AA96a80455C79b90076cD6fC6b1B;
            address spUsdtPauAlmProxy   = 0x982e90885e21cfDE0557A96bac1a65Fdafc0D29b;
            address usds                = addr.addr("USDS");
            address usdt                = addr.addr("USDT");

            assertEq(PauControllerTestLike(spUsdtPauController).proxy(), spUsdtPauAlmProxy, "TestError/spusdt-pau-proxy-mismatch");
            assertEq(
                swapAssetFacet.getInitiateSwapRateLimitKey(usds, spUsdtPauAlmProxy, spUsdtPauController, usdt),
                initRateLimits[0].key,
                "TestError/spark-sll-pau-invalid-usds-to-usdt-key"
            );
            assertEq(
                swapAssetFacet.getInitiateSwapRateLimitKey(usdt, spUsdtPauAlmProxy, spUsdtPauController, usds),
                initRateLimits[1].key,
                "TestError/spark-sll-pau-invalid-usdt-to-usds-key"
            );
        }

        // Check state before spell
        assertEq(beamState.cBeams(cBeam), 0, "TestError/spark-sll-pau-cbeam-already-added");
        assertEq(beamState.rateLimits(rateLimits), 0, "TestError/spark-sll-pau-rate-limits-already-added");
        assertEq(beamState.controllers(controller), 0, "TestError/spark-sll-pau-controller-already-added");
        assertEq(beamState.rateLimitsCBeams(rateLimits, cBeam), 0, "TestError/spark-sll-pau-rate-limits-pairing-already-set");
        assertEq(beamState.controllersCBeams(controller, cBeam), 0, "TestError/spark-sll-pau-controller-pairing-already-set");
        assertFalse(beamState.isControllerActionEnabled(removeSwapAssetKey, controller), "TestError/spark-sll-pau-controller-action-already-enabled");
        for (uint256 i = 0; i < initRateLimits.length; i++) {
            (uint256 maxAmount, uint256 slope) = beamState.getInitRateLimits(initRateLimits[i].key, rateLimits);
            assertEq(maxAmount, 0, "TestError/spark-sll-pau-init-max-amount-already-set");
            assertEq(slope, 0, "TestError/spark-sll-pau-init-slope-already-set");
        }

        // Execute spell
        _vote(address(spell));
        _scheduleWaitAndCast(address(spell));
        assertTrue(spell.done(), "TestError/spell-not-done");

        // Check registrations and pairings
        assertEq(beamState.cBeams(cBeam), 1, "TestError/spark-sll-pau-cbeam-not-added");
        assertEq(beamState.rateLimits(rateLimits), 1, "TestError/spark-sll-pau-rate-limits-not-added");
        assertEq(beamState.controllers(controller), 1, "TestError/spark-sll-pau-controller-not-added");
        assertEq(beamState.rateLimitsCBeams(rateLimits, cBeam), 1, "TestError/spark-sll-pau-rate-limits-pairing-not-set");
        assertEq(beamState.controllersCBeams(controller, cBeam), 1, "TestError/spark-sll-pau-controller-pairing-not-set");

        // Check the controller action is enabled for this Controller only, not as a general fallback
        assertEq(beamState.initControllerActions(removeSwapAssetKey, controller), 1, "TestError/spark-sll-pau-controller-action-not-enabled");
        assertEq(beamState.initControllerActions(removeSwapAssetKey, address(0)), 0, "TestError/spark-sll-pau-controller-action-enabled-globally");

        // Check the Spark SLL DPAU RateLimits keep the general PAS parameters, not rateLimit-specific overrides
        assertEq(beamState.hop(rateLimits), 0, "TestError/spark-sll-pau-hop-override-set");
        assertEq(beamState.maxChange(rateLimits), 0, "TestError/spark-sll-pau-max-change-override-set");
        assertEq(beamState.getHop(rateLimits), 16 hours, "TestError/spark-sll-pau-invalid-effective-hop");
        assertEq(beamState.getMaxChange(rateLimits), 120 * WAD / 100, "TestError/spark-sll-pau-invalid-effective-max-change");

        // Check initial rate limits are registered for these RateLimits only and match the currently set values
        for (uint256 i = 0; i < initRateLimits.length; i++) {
            (uint256 maxAmount, uint256 slope) = beamState.initRateLimits(initRateLimits[i].key, rateLimits);
            assertEq(maxAmount, initRateLimits[i].maxAmount, "TestError/spark-sll-pau-invalid-init-max-amount");
            assertEq(slope, initRateLimits[i].slope, "TestError/spark-sll-pau-invalid-init-slope");

            (uint256 generalMaxAmount, uint256 generalSlope) = beamState.initRateLimits(initRateLimits[i].key, address(0));
            assertEq(generalMaxAmount, 0, "TestError/spark-sll-pau-general-init-max-amount-set");
            assertEq(generalSlope, 0, "TestError/spark-sll-pau-general-init-slope-set");

            RateLimitsLike.RateLimitData memory active = RateLimitsLike(rateLimits).getRateLimitData(initRateLimits[i].key);
            assertEq(active.maxAmount, initRateLimits[i].maxAmount, "TestError/spark-sll-pau-unexpected-active-max-amount");
            assertEq(active.slope, initRateLimits[i].slope, "TestError/spark-sll-pau-unexpected-active-slope");
        }
    }

    function testSparkSllPauCBeamIntegration() public {
        PASConfiguratorTestLike configurator = PASConfiguratorTestLike(addr.addr("PAS_CONFIGURATOR"));
        address                 rateLimits   = addr.addr("SPARK_SLL_PAU_RATE_LIMITS");
        PauControllerTestLike   controller   = PauControllerTestLike(addr.addr("SPARK_SLL_PAU_CONTROLLER"));
        address                 cBeam        = wallets.addr("SPARK_PAS_CBEAM");
        address                 sparkProxy   = addr.addr("SPARK_SUBPROXY");
        bytes32                 defaultAdmin = bytes32(0);

        bytes32[] memory swapAssetIds = new bytes32[](1);
        swapAssetIds[0] = "SWAP_ASSET_FACET";
        bytes memory removeSwapAsset = abi.encodeCall(PauControllerTestLike.removeIntegrations, (swapAssetIds));

        SparkSllPauInitRateLimit[2] memory initRateLimits = _sparkSllPauInitRateLimits();

        _vote(address(spell));
        _scheduleWaitAndCast(address(spell));
        assertTrue(spell.done(), "TestError/spell-not-done");

        // Check cBEAM paths revert until Spark authorizes the Configurator
        vm.startPrank(cBeam);
        vm.expectRevert();
        configurator.setRateLimit(rateLimits, initRateLimits[0].key, 0, 0);
        vm.expectRevert();
        configurator.callControllerAction(address(controller), removeSwapAsset);
        vm.stopPrank();

        // Simulate the Spark spell: authorize the Configurator and wiring SWAP_ASSET_FACET into the Controller
        vm.startPrank(sparkProxy);
        AccessControlTestLike(controller.accessControls()).grantRole(defaultAdmin, address(configurator));
        AccessControlTestLike(rateLimits).grantRole(defaultAdmin, address(configurator));
        controller.updateIntegrations(swapAssetIds);
        vm.stopPrank();
        assertEq(controller.getConfig("SWAP_ASSET_FACET").facet, 0x68A6f3b1d189d00A226A8C710B45a4bb93A74B79, "TestError/spark-sll-pau-swap-asset-not-wired");

        // Check only the paired cBEAM can change the rate limits
        vm.expectRevert("Configurator/not-authorized-ratelimits-cBeam");
        configurator.setRateLimit(rateLimits, initRateLimits[0].key, 0, 0);

        // Check cBEAM can update both swap rate limits within the registered initial values and the PAS bounds
        for (uint256 i = 0; i < initRateLimits.length; i++) {
            _checkSparkSllPauRateLimitUpdates(configurator, rateLimits, cBeam, initRateLimits[i]);
        }

        // Check only the paired cBEAM can call the whitelisted controller action
        vm.expectRevert("Configurator/not-authorized-controller-cBeam");
        configurator.callControllerAction(address(controller), removeSwapAsset);

        // Check cBEAM cannot call a non-whitelisted controller action
        vm.prank(cBeam);
        vm.expectRevert("Configurator/not-valid-data");
        configurator.callControllerAction(address(controller), abi.encodeCall(PauControllerTestLike.updateIntegrations, (swapAssetIds)));

        // Check cBEAM can remove the SWAP_ASSET_FACET integration in an emergency
        vm.prank(cBeam);
        configurator.callControllerAction(address(controller), removeSwapAsset);
        assertEq(controller.getConfig("SWAP_ASSET_FACET").facet, address(0), "TestError/spark-sll-pau-swap-asset-not-removed");
    }

    function _checkSparkSllPauRateLimitUpdates(
        PASConfiguratorTestLike configurator,
        address rateLimits,
        address cBeam,
        SparkSllPauInitRateLimit memory init
    ) internal {
        PASBeamStateTestLike beamState = PASBeamStateTestLike(addr.addr("PAS_STATE"));
        uint256 hop       = beamState.getHop(rateLimits);
        uint256 maxChange = beamState.getMaxChange(rateLimits);

        vm.startPrank(cBeam);

        // Lower the rate limit to zero (protective reduction, no hop required)
        configurator.setRateLimit(rateLimits, init.key, 0, 0);
        _checkSparkSllPauRateLimit(rateLimits, init.key, 0, 0);

        // From zero, maxChange allows no increase, so values above the registered initial rate limit are rejected
        vm.expectRevert("Configurator/exceeds-max-amount");
        configurator.setRateLimit(rateLimits, init.key, init.maxAmount + 1, init.slope);
        vm.expectRevert("Configurator/exceeds-max-slope");
        configurator.setRateLimit(rateLimits, init.key, init.maxAmount, init.slope + 1);

        // The registered initial rate limit can be restored from any value
        configurator.setRateLimit(rateLimits, init.key, init.maxAmount, init.slope);
        _checkSparkSllPauRateLimit(rateLimits, init.key, init.maxAmount, init.slope);

        // A further increase must wait for the hop
        vm.expectRevert("Configurator/increment-too-soon");
        configurator.setRateLimit(rateLimits, init.key, init.maxAmount * maxChange / WAD, init.slope);

        skip(hop);

        // After the hop, increases are bounded by maxChange
        vm.expectRevert("Configurator/exceeds-max-amount");
        configurator.setRateLimit(rateLimits, init.key, init.maxAmount * maxChange / WAD + 1, init.slope);
        vm.expectRevert("Configurator/exceeds-max-slope");
        configurator.setRateLimit(rateLimits, init.key, init.maxAmount, init.slope * maxChange / WAD + 1);

        configurator.setRateLimit(rateLimits, init.key, init.maxAmount * maxChange / WAD, init.slope * maxChange / WAD);
        _checkSparkSllPauRateLimit(rateLimits, init.key, init.maxAmount * maxChange / WAD, init.slope * maxChange / WAD);

        vm.stopPrank();
    }

    function _checkSparkSllPauRateLimit(address rateLimits, bytes32 key, uint256 maxAmount, uint256 slope) internal view {
        RateLimitsLike.RateLimitData memory data = RateLimitsLike(rateLimits).getRateLimitData(key);
        assertEq(data.maxAmount, maxAmount, "TestError/spark-sll-pau-unexpected-rate-limit-max-amount");
        assertEq(data.slope, slope, "TestError/spark-sll-pau-unexpected-rate-limit-slope");
    }

    struct TestHaloRateLimit {
        bytes32 key;
        uint256 maxAmount;
        uint256 slope;
    }

    // Initial rate limits set by the separate Test Halo spell
    // source: https://forum.skyeco.com/t/technical-scope-for-the-test-halo-launch-and-nfat-facility-initialization/28543/1
    function _testHaloRateLimits() internal view returns (TestHaloRateLimit[3] memory) {
        address facility = addr.addr("TEST_HALO_NFAT_FACILITY");
        address usds     = addr.addr("USDS");

        return [
            // NFAT issuance to the Osero ALMProxy
            TestHaloRateLimit({
                key:       keccak256(abi.encode(keccak256("LIMIT_NFAT_HALO_ISSUE"), facility, addr.addr("OSERO_ALM_PROXY"))),
                maxAmount: 5_000_000 * WAD,
                slope:     11_574_074_074_074_074_074 // Note: 1_000_000 USDS / 1 days
            }),
            // NFAT principal repayment
            TestHaloRateLimit({
                key:       keccak256(abi.encode(keccak256("LIMIT_NFAT_HALO_REPAY_PRINCIPAL"), usds, facility)),
                maxAmount: 50_000_000 * WAD,
                slope:     578_703_703_703_703_703_703 // Note: 50_000_000 USDS / 1 days
            }),
            // NFAT interest repayment
            TestHaloRateLimit({
                key:       keccak256(abi.encode(keccak256("LIMIT_NFAT_HALO_REPAY_INTEREST"), usds, facility)),
                maxAmount: 1_000_000 * WAD,
                slope:     11_574_074_074_074_074_074 // Note: 1_000_000 USDS / 1 days
            })
        ];
    }

    function testTestHaloCBeamActivation() public {
        PASBeamStateTestLike beamState  = PASBeamStateTestLike(addr.addr("PAS_STATE"));
        address              rateLimits = addr.addr("TEST_HALO_RATE_LIMITS");
        address              controller = addr.addr("TEST_HALO_CONTROLLER");
        address              cBeam      = wallets.addr("TEST_HALO_PAS_CBEAM");

        TestHaloRateLimit[3] memory haloRateLimits = _testHaloRateLimits();

        // Check the rate limit keys match the technical scope
        assertEq(haloRateLimits[0].key, 0x1b3adcdc77e43fd4c06a965d4563cdb2e9c758e7c3320092a9be7313f33a48c7, "TestError/test-halo-invalid-issue-key");
        assertEq(haloRateLimits[1].key, 0x52fd2c3f2939dbfc437a1bfc33c0ec043b8e0b62ddd3ca514f8d571a9b8d784e, "TestError/test-halo-invalid-repay-principal-key");
        assertEq(haloRateLimits[2].key, 0x4e9d99704b5f09052f571cd68857ba0c4a95f8d7549e01d1615a741ca0b49ad0, "TestError/test-halo-invalid-repay-interest-key");

        // Check the RateLimits belong to the Controller
        assertEq(PauControllerTestLike(controller).rateLimits(), rateLimits, "TestError/test-halo-rate-limits-mismatch");

        // Any Controller action, e.g. the emergency removal of the NFAT Halo integration
        bytes32[] memory nfatHaloIds = new bytes32[](1);
        nfatHaloIds[0] = "NFAT_HALO_FACET";
        bytes32 removeNfatHaloKey = keccak256(abi.encodeCall(PauControllerTestLike.removeIntegrations, (nfatHaloIds)));

        // Check state before spell
        assertEq(beamState.cBeams(cBeam), 0, "TestError/test-halo-cbeam-already-added");
        assertEq(beamState.rateLimits(rateLimits), 0, "TestError/test-halo-rate-limits-already-added");
        assertEq(beamState.controllers(controller), 0, "TestError/test-halo-controller-already-added");
        assertEq(beamState.rateLimitsCBeams(rateLimits, cBeam), 0, "TestError/test-halo-rate-limits-pairing-already-set");
        assertEq(beamState.controllersCBeams(controller, cBeam), 0, "TestError/test-halo-controller-pairing-already-set");

        // Execute spell
        _vote(address(spell));
        _scheduleWaitAndCast(address(spell));
        assertTrue(spell.done(), "TestError/spell-not-done");

        // Check registrations and pairings
        assertEq(beamState.cBeams(cBeam), 1, "TestError/test-halo-cbeam-not-added");
        assertEq(beamState.rateLimits(rateLimits), 1, "TestError/test-halo-rate-limits-not-added");
        assertEq(beamState.controllers(controller), 1, "TestError/test-halo-controller-not-added");
        assertEq(beamState.rateLimitsCBeams(rateLimits, cBeam), 1, "TestError/test-halo-rate-limits-pairing-not-set");
        assertEq(beamState.controllersCBeams(controller, cBeam), 1, "TestError/test-halo-controller-pairing-not-set");

        // Check the Test Halo RateLimits keep the general PAS parameters, not rateLimit-specific overrides
        assertEq(beamState.hop(rateLimits), 0, "TestError/test-halo-hop-override-set");
        assertEq(beamState.maxChange(rateLimits), 0, "TestError/test-halo-max-change-override-set");
        assertEq(beamState.getHop(rateLimits), 16 hours, "TestError/test-halo-invalid-effective-hop");
        assertEq(beamState.getMaxChange(rateLimits), 120 * WAD / 100, "TestError/test-halo-invalid-effective-max-change");

        // Check no initial rate limits are registered for the pilot keys, neither for these RateLimits nor as a general fallback
        for (uint256 i = 0; i < haloRateLimits.length; i++) {
            (uint256 maxAmount, uint256 slope) = beamState.initRateLimits(haloRateLimits[i].key, rateLimits);
            assertEq(maxAmount, 0, "TestError/test-halo-init-max-amount-set");
            assertEq(slope, 0, "TestError/test-halo-init-slope-set");

            (maxAmount, slope) = beamState.initRateLimits(haloRateLimits[i].key, address(0));
            assertEq(maxAmount, 0, "TestError/test-halo-general-init-max-amount-set");
            assertEq(slope, 0, "TestError/test-halo-general-init-slope-set");
        }

        // Check no Controller action is enabled
        assertFalse(beamState.isControllerActionEnabled(removeNfatHaloKey, controller), "TestError/test-halo-controller-action-enabled");
    }

    function testTestHaloCBeamIntegration() public {
        PASConfiguratorTestLike configurator = PASConfiguratorTestLike(addr.addr("PAS_CONFIGURATOR"));
        RateLimitsTestLike      rateLimits   = RateLimitsTestLike(addr.addr("TEST_HALO_RATE_LIMITS"));
        address                 controller   = addr.addr("TEST_HALO_CONTROLLER");
        address                 cBeam        = wallets.addr("TEST_HALO_PAS_CBEAM");
        address                 haloProxy    = addr.addr("TEST_HALO_SUBPROXY");

        TestHaloRateLimit[3] memory haloRateLimits = _testHaloRateLimits();

        bytes32[] memory nfatHaloIds = new bytes32[](1);
        nfatHaloIds[0] = "NFAT_HALO_FACET";

        _vote(address(spell));
        _scheduleWaitAndCast(address(spell));
        assertTrue(spell.done(), "TestError/spell-not-done");

        // Check cBEAM cannot update the rate limits until Test Halo authorizes the Configurator
        vm.prank(cBeam);
        vm.expectRevert();
        configurator.setRateLimit(address(rateLimits), haloRateLimits[0].key, 0, 0);

        // Simulate the Test Halo spell: set the initial rate limits and authorize the Configurator on the RateLimits
        vm.startPrank(haloProxy);
        for (uint256 i = 0; i < haloRateLimits.length; i++) {
            rateLimits.setRateLimitData(haloRateLimits[i].key, haloRateLimits[i].maxAmount, haloRateLimits[i].slope);
        }
        AccessControlTestLike(address(rateLimits)).grantRole(bytes32(0), address(configurator));
        vm.stopPrank();

        // Check only the paired cBEAM can change the rate limits
        vm.expectRevert("Configurator/not-authorized-ratelimits-cBeam");
        configurator.setRateLimit(address(rateLimits), haloRateLimits[0].key, 0, 0);

        // Check cBEAM can update the rate limits within the PAS bounds
        for (uint256 i = 0; i < haloRateLimits.length; i++) {
            uint256 snapshot = vm.snapshotState();
            _checkTestHaloRateLimitUpdates(configurator, address(rateLimits), cBeam, haloRateLimits[i]);
            vm.revertToStateAndDelete(snapshot);
        }

        bytes memory removeNfatHalo = abi.encodeCall(PauControllerTestLike.removeIntegrations, (nfatHaloIds));

        // Check only the paired cBEAM can call Controller actions
        vm.expectRevert("Configurator/not-authorized-controller-cBeam");
        configurator.callControllerAction(controller, removeNfatHalo);

        // Check cBEAM cannot call Controller action, since none is enabled
        vm.prank(cBeam);
        vm.expectRevert("Configurator/not-valid-data");
        configurator.callControllerAction(controller, removeNfatHalo);
    }

    function _checkTestHaloRateLimitUpdates(
        PASConfiguratorTestLike configurator,
        address rateLimits,
        address cBeam,
        TestHaloRateLimit memory init
    ) internal {
        PASBeamStateTestLike beamState = PASBeamStateTestLike(addr.addr("PAS_STATE"));
        uint256 hop       = beamState.getHop(rateLimits);
        uint256 maxChange = beamState.getMaxChange(rateLimits);
        uint256 maxAmount = init.maxAmount * maxChange / WAD;
        uint256 slope     = init.slope * maxChange / WAD;

        vm.startPrank(cBeam);

        // Increases are bounded by maxChange
        vm.expectRevert("Configurator/exceeds-max-amount");
        configurator.setRateLimit(rateLimits, init.key, maxAmount + 1, init.slope);
        vm.expectRevert("Configurator/exceeds-max-slope");
        configurator.setRateLimit(rateLimits, init.key, init.maxAmount, slope + 1);

        // The first increase is allowed immediately
        configurator.setRateLimit(rateLimits, init.key, maxAmount, slope);
        _checkTestHaloRateLimit(rateLimits, init.key, maxAmount, slope);

        // A further increase must wait for the hop
        vm.expectRevert("Configurator/increment-too-soon");
        configurator.setRateLimit(rateLimits, init.key, maxAmount * maxChange / WAD, slope);

        skip(hop);

        configurator.setRateLimit(rateLimits, init.key, maxAmount * maxChange / WAD, slope * maxChange / WAD);
        _checkTestHaloRateLimit(rateLimits, init.key, maxAmount * maxChange / WAD, slope * maxChange / WAD);

        // Lower the rate limit to zero (protective reduction, no hop required)
        configurator.setRateLimit(rateLimits, init.key, 0, 0);
        _checkTestHaloRateLimit(rateLimits, init.key, 0, 0);

        // Without registered initial rate limits, cBEAM cannot restore the rate limit from zero
        skip(hop);
        vm.expectRevert("Configurator/exceeds-max-amount");
        configurator.setRateLimit(rateLimits, init.key, init.maxAmount, init.slope);

        vm.stopPrank();
    }

    function _checkTestHaloRateLimit(address rateLimits, bytes32 key, uint256 maxAmount, uint256 slope) internal view {
        RateLimitsLike.RateLimitData memory data = RateLimitsLike(rateLimits).getRateLimitData(key);
        assertEq(data.maxAmount, maxAmount, "TestError/test-halo-unexpected-rate-limit-max-amount");
        assertEq(data.slope, slope, "TestError/test-halo-unexpected-rate-limit-slope");
    }

    function _checkBeaconSelectorsNotDispatched(address beacon, IEnumerableIntegrations.Config memory config) internal view {
        for (uint256 i = 0; i < config.wires.length; i++) {
            (address facet,) = BeaconTestLike(beacon).getDispatch(config.wires[i].callSelector);
            assertEq(facet, address(0), "TestError/selector-already-dispatched");
        }
    }

    function _toBeaconTestConfig(IEnumerableIntegrations.Config memory config) internal pure returns (BeaconTestLike.IntegrationConfig memory) {
        return abi.decode(abi.encode(config), (BeaconTestLike.IntegrationConfig));
    }
}
