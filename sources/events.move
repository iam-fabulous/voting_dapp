module voting_dapp::events;

use std::string::{Self, String};

public struct PollCreated has copy, drop {
    poll_id: ID,
    creator: address,
    title: String,
    options_count: u64,
    start_time: u64,
    end_time: u64
}

    public struct PollClosed has copy, drop {
        poll_id: ID,
        total_votes: u64,
        winner_option: String,
        winner_votes: u64
    }

    public struct LeaderboardUpdated has copy, drop {
        poll_id: ID,
        leading_option: String,
        leading_votes: u64,
        total_votes: u64
    }