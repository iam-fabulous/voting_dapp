  module voting_dapp::constants;
  
    const MIN_OPTIONS: u64 = 2;
    const MAX_OPTIONS: u64 = 10;
    const MIN_DURATION: u64 = 300000; // 5 minutes in milliseconds
    const MAX_DURATION: u64 = 604800000; // 7 days in milliseconds


public fun min_options(): u64 { MIN_OPTIONS }
public fun max_options(): u64 { MAX_OPTIONS }
public fun min_duration(): u64 { MIN_DURATION }
public fun max_duration(): u64 { MAX_DURATION }