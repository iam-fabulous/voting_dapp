module voting_dapp::vote_management;

use sui::object::{Self, UID, ID};

// use voting_dapp::poll_management::{Self}

public struct VoteRecord has key{
    id: UID,
    poll_id: ID,
    voter: address,
    option_index: u64,
    timestamp: u64,
}