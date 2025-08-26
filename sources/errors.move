   module voting_dapp::errors;

    const E_INVALID_POLL_DURATION: u64 = 1;
    const E_POLL_NOT_ACTIVE: u64 = 2;
    const E_POLL_EXPIRED: u64 = 3;
    const E_POLL_NOT_STARTED: u64 = 4;
    const E_INSUFFICIENT_OPTIONS: u64 = 5;
    const E_OPTION_LIMIT_EXCEEDED: u64 = 6;
    const E_UNAUTHORIZED: u64 = 7;
    const E_EMPTY_TITLE: u64 = 8;
    const E_EMPTY_DESCRIPTION: u64 = 9;

    public fun invalid_poll_duration(): u64 { E_INVALID_DURATION }
    public fun poll_not_active(): u64 { E_POLL_NOT_ACTIVE }
    public fun poll_expired(): u64 { E_POLL_EXPIRED }
    public fun poll_not_started(): u64 { E_POLL_NOT_STARTED }
    public fun insufficient_options(): u64 { E_INSUFFICIENT_OPTIONS }
    public fun option_limit_exceeded(): u64 { E_OPTION_LIMIT_EXCEEDED }
    public fun unauthorized(): u64 { E_UNAUTHORIZED }
    public fun empty_title(): u64 { E_EMPTY_TITLE }
    public fun empty_description(): u64 { E_EMPTY_DESCRIPTION }
