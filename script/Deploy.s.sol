// SPDX-License-Identifier: MIT

pragma solidity ^0.8.3;

import {DAOContract} from "../src/DAOContract.sol";
import {Script} from "../lib/forge-std/src/Script.sol";

contract IdanTokenScript is Script {
    function run() public {
        uint pk = vm.envUint("PRIVATE_KEY");

        vm.startBroadcast(pk);

        address token = 0x3ff435a2C1845Bd4c18444Ca4D4491cb45DD8659;
        uint256 quorum = 50;
        uint256 duration = 3 minutes;

        DAOContract daoContract = new DAOContract(
            token,
            quorum, 
            duration
        );

        vm.stopBroadcast();
    }
}