module voting_dapp::init;

fun init(ctx: &mut TxContext) {
        // Create admin capability
        let admin_cap = AdminCap {
            id: object::new(ctx)
        };
        
        // Create poll registry
        let registry = PollRegistry {
            id: object::new(ctx),
            active_polls: vector::empty(),
            completed_polls: vector::empty(),
            total_polls_created: 0
        };
        
        // Transfer admin cap to deployer
        transfer::transfer(admin_cap, tx_context::sender(ctx));
        
        // Share poll registry
        transfer::share_object(registry);
    }