module voting_dapp::poll_management;

    use std::string::{Self, String};
    use std::vector;
    use std::option::{Self, Option};
    use sui::object::{Self, ID, UID};
    use sui::transfer;
    use sui::tx_context::{Self, TxContext};
    use sui::table::{Self, Table};
    use sui::clock::{Self, Clock};
    use sui::event;


    public struct Poll has key, store{
        id: UID,
        title: String,
        description: String,
        options: vector<String>,
        option_votes: vector<u64>,
        creator: address,
        start_time: u64,
        end_time: u64,
        is_active: bool,
        voters: Table<address, bool>,
        total_votes: u64,
        leaderboard: vector<LeaderboardEntry>
    }

    public struct LeaderboardEntry has store, copy, drop{
        option_index: u64,
        option_text: String,
        vote_count: u64,
        percentage: u64,
        rank: u64
    }

    public struct AdminCap has key {
        id: UID
    }

    public struct PollRegistry has key {
        id: UID,
        active_polls: vector<ID>,
        completed_polls: vector<ID>,
        total_polls_created: u64
    }


// ===== Poll Creation =====
    
    /// Create a new poll
    public fun create_poll(
        registry: &mut PollRegistry,
        title: vector<u8>,
        description: vector<u8>,
        options: vector<vector<u8>>,
        duration_ms: u64,
        clock: &Clock,
        ctx: &mut TxContext
    ): ID {
        // Validate inputs
        let title_str = string::utf8(title);
        let description_str = string::utf8(description);
        assert!(!string::is_empty(&title_str), E_EMPTY_TITLE);
        assert!(!string::is_empty(&description_str), E_EMPTY_DESCRIPTION);
        
        let options_count = vector::length(&options);
        assert!(options_count >= MIN_OPTIONS, E_INSUFFICIENT_OPTIONS);
        assert!(options_count <= MAX_OPTIONS, E_OPTION_LIMIT_EXCEEDED);
        assert!(duration_ms >= MIN_DURATION && duration_ms <= MAX_DURATION, E_INVALID_POLL_DURATION);

        // Convert options to strings
        let mut options_str = vector::empty<String>();
        let mut option_votes = vector::empty<u64>();
        let mut index = 0;
        
        while (index < options_count) {
            let option = string::utf8(*vector::borrow(&options, index));
            vector::push_back(&mut options_str, option);
            vector::push_back(&mut votes_count, 0);
            index = index + 1;
        };

        // Set timing
        let current_time = clock::timestamp_ms(clock);
        let start_time = current_time;
        let end_time = current_time + duration_ms;

        // Create poll
        let poll_id = object::new(ctx);
        let poll_id_copy = object::uid_to_inner(&poll_id);
        
        let poll = Poll {
            id: poll_id,
            title: title_str,
            description: description_str,
            options: options_str,
            votes,
            creator: tx_context::sender(ctx),
            start_time,
            end_time,
            is_active: true,
            voters: table::new(ctx),
            total_votes: 0,
            leaderboard: vector::empty()
        };

        // Update registry
        vector::push_back(&mut registry.active_polls, poll_id_copy);
        registry.total_polls_created = registry.total_polls_created + 1;

        // Emit event
        event::emit(PollCreated {
            poll_id: poll_id_copy,
            creator: tx_context::sender(ctx),
            title: title_str,
            options_count,
            start_time,
            end_time
        });

        // Share the poll object
        transfer::share_object(poll);
        
        poll_id_copy
    }


    // ===== Poll Status Management =====
    
    /// Close a poll manually (only creator or admin can do this)
    public fun close_poll(
        _admin_cap: &AdminCap,
        registry: &mut PollRegistry,
        poll: &mut Poll,
        clock: &Clock
    ) {
        assert!(poll.is_active, E_POLL_NOT_ACTIVE);
        
        poll.is_active = false;
        let poll_id = object::uid_to_inner(&poll.id);
        
        // Move from active to completed
        let (found, index) = vector::index_of(&registry.active_polls, &poll_id);
        if (found) {
            vector::remove(&mut registry.active_polls, index);
            vector::push_back(&mut registry.completed_polls, poll_id);
        };

        // Get winner information
        let (winner_option, winner_votes) = get_winner(poll);
        
        // Emit event
        event::emit(PollClosed {
            poll_id,
            total_votes: poll.total_votes,
            winner_option,
            winner_votes
        });
    }

    /// Check if poll has expired and close it automatically
    public fun check_and_close_expired_poll(
        registry: &mut PollRegistry,
        poll: &mut Poll,
        clock: &Clock
    ) {
        let current_time = clock::timestamp_ms(clock);
        
        if (poll.is_active && current_time >= poll.end_time) {
            poll.is_active = false;
            let poll_id = object::uid_to_inner(&poll.id);
            
            // Move from active to completed
            let (found, index) = vector::index_of(&registry.active_polls, &poll_id);
            if (found) {
                vector::remove(&mut registry.active_polls, index);
                vector::push_back(&mut registry.completed_polls, poll_id);
            };

            // Get winner information
            let (winner_option, winner_votes) = get_winner(poll);
            
            // Emit event
            event::emit(PollClosed {
                poll_id,
                total_votes: poll.total_votes,
                winner_option,
                winner_votes
            });
        }
    }

    // ===== Poll Validation =====
    
    /// Check if poll is currently active and within time bounds
    public fun is_poll_valid(poll: &Poll, clock: &Clock): bool {
        if (!poll.is_active) {
            return false
        };
        
        let current_time = clock::timestamp_ms(clock);
        current_time >= poll.start_time && current_time < poll.end_time
    }

    /// Validate poll before voting
    public fun validate_poll_for_voting(poll: &Poll, clock: &Clock) {
        assert!(poll.is_active, E_POLL_NOT_ACTIVE);
        
        let current_time = clock::timestamp_ms(clock);
        assert!(current_time >= poll.start_time, E_POLL_NOT_STARTED);
        assert!(current_time < poll.end_time, E_POLL_EXPIRED);
    }

    // ===== Leaderboard Management =====
    
    /// Update leaderboard after each vote
    public fun update_leaderboard(poll: &mut Poll) {
        let mut leaderboard = vector::empty<LeaderboardEntry>();
        let options_length = vector::length(&poll.options);
        let mut i = 0;
        
        // Create leaderboard entries
        while (i < options_length) {
            let vote_count = *vector::borrow(&poll.votes, i);
            let option_text = *vector::borrow(&poll.options, i);
            let percentage = if (poll.total_votes > 0) {
                (vote_count * 10000) / poll.total_votes // Multiply by 10000 for precision
            } else { 0 };
            
            let entry = LeaderboardEntry {
                option_index: i,
                option_text,
                vote_count,
                percentage,
                rank: 0 // Will be set after sorting
            };
            vector::push_back(&mut leaderboard, entry);
            i = i + 1;
        };
        
        // Sort by vote count (descending)
        sort_leaderboard(&mut leaderboard);
        
        // Assign ranks
        assign_ranks(&mut leaderboard);
        
        poll.leaderboard = leaderboard;

        // Emit leaderboard update event
        if (vector::length(&leaderboard) > 0) {
            let leading_entry = vector::borrow(&leaderboard, 0);
            event::emit(LeaderboardUpdated {
                poll_id: object::uid_to_inner(&poll.id),
                leading_option: leading_entry.option_text,
                leading_votes: leading_entry.vote_count,
                total_votes: poll.total_votes
            });
        };
    }

    /// Sort leaderboard by vote count (descending)
    fun sort_leaderboard(leaderboard: &mut vector<LeaderboardEntry>) {
        let length = vector::length(leaderboard);
        if (length <= 1) return;
        
        // Bubble sort for simplicity (can be optimized with quicksort for larger datasets)
        let mut i = 0;
        while (i < length - 1) {
            let mut j = 0;
            while (j < length - i - 1) {
                let current = vector::borrow(leaderboard, j);
                let next = vector::borrow(leaderboard, j + 1);
                
                if (current.vote_count < next.vote_count) {
                    vector::swap(leaderboard, j, j + 1);
                };
                j = j + 1;
            };
            i = i + 1;
        };
    }

    /// Assign ranks handling ties
    fun assign_ranks(leaderboard: &mut vector<LeaderboardEntry>) {
        let length = vector::length(leaderboard);
        let mut current_rank = 1;
        let mut i = 0;
        
        while (i < length) {
            let entry = vector::borrow_mut(leaderboard, i);
            entry.rank = current_rank;
            
            // Check for ties with next entry
            if (i + 1 < length) {
                let next_entry = vector::borrow(leaderboard, i + 1);
                if (entry.vote_count != next_entry.vote_count) {
                    current_rank = i + 2; // Skip ranks for tied positions
                };
            };
            i = i + 1;
        };
    }