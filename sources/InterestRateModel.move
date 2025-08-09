module ramya_addr::InterestRateModel {
    
    /// Constants for interest rate calculation
    const BASE_RATE: u64 = 200; // 2% base rate (in basis points)
    const SLOPE_1: u64 = 400;   // 4% slope for low utilization
    const SLOPE_2: u64 = 6000;  // 60% slope for high utilization
    const OPTIMAL_UTILIZATION: u64 = 8000; // 80% optimal utilization
    const MAX_UTILIZATION: u64 = 10000; // 100% utilization
    
    /// Error codes
    const E_INVALID_UTILIZATION: u64 = 1;
    const E_POOL_NOT_EXISTS: u64 = 2;
    
    /// Struct representing a lending pool with interest rate data
    struct LendingPool has store, key {
        total_supplied: u64,    // Total tokens supplied to the pool
        total_borrowed: u64,    // Total tokens borrowed from the pool
        current_rate: u64,      // Current interest rate (in basis points)
        utilization: u64,       // Current utilization rate (in basis points)
    }
    
    /// Function to initialize a new lending pool
    public fun initialize_pool(owner: &signer, initial_supply: u64) {
        let pool = LendingPool {
            total_supplied: initial_supply,
            total_borrowed: 0,
            current_rate: BASE_RATE,
            utilization: 0,
        };
        move_to(owner, pool);
    }
    
    /// Function to calculate and update interest rate based on utilization
    public fun update_interest_rate(pool_owner: address) acquires LendingPool {
        let pool = borrow_global_mut<LendingPool>(pool_owner);
        
        // Calculate utilization rate (borrowed / supplied * 10000 for basis points)
        let utilization_rate = if (pool.total_supplied == 0) {
            0
        } else {
            (pool.total_borrowed * MAX_UTILIZATION) / pool.total_supplied
        };
        
        assert!(utilization_rate <= MAX_UTILIZATION, E_INVALID_UTILIZATION);
        
        // Calculate interest rate based on utilization
        let interest_rate = if (utilization_rate <= OPTIMAL_UTILIZATION) {
            // Below optimal: Base rate + (utilization * slope1 / optimal)
            BASE_RATE + ((utilization_rate * SLOPE_1) / OPTIMAL_UTILIZATION)
        } else {
            // Above optimal: Base rate + slope1 + ((utilization - optimal) * slope2 / (max - optimal))
            let excess_utilization = utilization_rate - OPTIMAL_UTILIZATION;
            let remaining_capacity = MAX_UTILIZATION - OPTIMAL_UTILIZATION;
            BASE_RATE + SLOPE_1 + ((excess_utilization * SLOPE_2) / remaining_capacity)
        };
        
        // Update pool data
        pool.utilization = utilization_rate;
        pool.current_rate = interest_rate;
    }
}