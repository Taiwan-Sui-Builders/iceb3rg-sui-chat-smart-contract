#[test_only]
module chat_platform::config_tests {
    use sui::test_scenario as ts;
    use chat_platform::config::{Self, AppConfig, AdminCap};

    // Test addresses
    const ADMIN: address = @0xAD;
    const USER: address = @0x1;

    // Error codes
    const EWrongVersion: u64 = 1000;

    // ======== Test: Config Initialization ========

    #[test]
    fun test_config_init_success() {
        let mut scenario = ts::begin(ADMIN);
        
        // Initialize config
        {
            config::init_for_testing(ts::ctx(&mut scenario));
        };
        
        // Verify AdminCap was transferred to ADMIN
        ts::next_tx(&mut scenario, ADMIN);
        {
            assert!(ts::has_most_recent_for_sender<AdminCap>(&scenario), 0);
            let admin_cap = ts::take_from_sender<AdminCap>(&scenario);
            ts::return_to_sender(&scenario, admin_cap);
        };
        
        // Verify AppConfig was shared
        ts::next_tx(&mut scenario, ADMIN);
        {
            assert!(ts::has_most_recent_shared<AppConfig>(), 1);
        };
        
        ts::end(scenario);
    }

    // ======== Test: Version Management ========

    #[test]
    fun test_set_version_by_admin() {
        let mut scenario = ts::begin(ADMIN);
        
        // Initialize
        {
            config::init_for_testing(ts::ctx(&mut scenario));
        };
        
        // Admin updates version
        ts::next_tx(&mut scenario, ADMIN);
        {
            let admin_cap = ts::take_from_sender<AdminCap>(&scenario);
            let mut config = ts::take_shared<AppConfig>(&scenario);
            
            config::set_version(&admin_cap, &mut config, 2);
            
            ts::return_to_sender(&scenario, admin_cap);
            ts::return_shared(config);
        };
        
        ts::end(scenario);
    }

    #[test]
    #[expected_failure]
    fun test_check_version_fails_after_update() {
        let mut scenario = ts::begin(ADMIN);
        
        // Initialize
        {
            config::init_for_testing(ts::ctx(&mut scenario));
        };
        
        // Admin updates version to 2
        ts::next_tx(&mut scenario, ADMIN);
        {
            let admin_cap = ts::take_from_sender<AdminCap>(&scenario);
            let mut config = ts::take_shared<AppConfig>(&scenario);
            
            config::set_version(&admin_cap, &mut config, 2);
            
            ts::return_to_sender(&scenario, admin_cap);
            ts::return_shared(config);
        };
        
        // Check version (should fail because version is now 2, but code expects 1)
        ts::next_tx(&mut scenario, USER);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            
            config::check_version(&config); // Should fail
            
            ts::return_shared(config);
        };
        
        ts::end(scenario);
    }

    #[test]
    fun test_check_version_success() {
        let mut scenario = ts::begin(ADMIN);
        
        // Initialize
        {
            config::init_for_testing(ts::ctx(&mut scenario));
        };
        
        // Check version (should succeed with initial version 1)
        ts::next_tx(&mut scenario, USER);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            
            config::check_version(&config); // Should succeed
            
            ts::return_shared(config);
        };
        
        ts::end(scenario);
    }

    #[test]
    fun test_multiple_version_updates() {
        let mut scenario = ts::begin(ADMIN);
        
        // Initialize
        {
            config::init_for_testing(ts::ctx(&mut scenario));
        };
        
        // Update to version 2
        ts::next_tx(&mut scenario, ADMIN);
        {
            let admin_cap = ts::take_from_sender<AdminCap>(&scenario);
            let mut config = ts::take_shared<AppConfig>(&scenario);
            
            config::set_version(&admin_cap, &mut config, 2);
            
            ts::return_to_sender(&scenario, admin_cap);
            ts::return_shared(config);
        };
        
        // Update to version 3
        ts::next_tx(&mut scenario, ADMIN);
        {
            let admin_cap = ts::take_from_sender<AdminCap>(&scenario);
            let mut config = ts::take_shared<AppConfig>(&scenario);
            
            config::set_version(&admin_cap, &mut config, 3);
            
            ts::return_to_sender(&scenario, admin_cap);
            ts::return_shared(config);
        };
        
        // Update back to version 1
        ts::next_tx(&mut scenario, ADMIN);
        {
            let admin_cap = ts::take_from_sender<AdminCap>(&scenario);
            let mut config = ts::take_shared<AppConfig>(&scenario);
            
            config::set_version(&admin_cap, &mut config, 1);
            
            ts::return_to_sender(&scenario, admin_cap);
            ts::return_shared(config);
        };
        
        // Now check_version should succeed again
        ts::next_tx(&mut scenario, USER);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            
            config::check_version(&config);
            
            ts::return_shared(config);
        };
        
        ts::end(scenario);
    }

    #[test]
    fun test_set_version_to_same_value() {
        let mut scenario = ts::begin(ADMIN);
        
        // Initialize
        {
            config::init_for_testing(ts::ctx(&mut scenario));
        };
        
        // Set version to 1 (same as current)
        ts::next_tx(&mut scenario, ADMIN);
        {
            let admin_cap = ts::take_from_sender<AdminCap>(&scenario);
            let mut config = ts::take_shared<AppConfig>(&scenario);
            
            config::set_version(&admin_cap, &mut config, 1);
            
            ts::return_to_sender(&scenario, admin_cap);
            ts::return_shared(config);
        };
        
        // Check version should still work
        ts::next_tx(&mut scenario, USER);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            
            config::check_version(&config);
            
            ts::return_shared(config);
        };
        
        ts::end(scenario);
    }

    #[test]
    fun test_set_version_to_zero() {
        let mut scenario = ts::begin(ADMIN);
        
        // Initialize
        {
            config::init_for_testing(ts::ctx(&mut scenario));
        };
        
        // Set version to 0
        ts::next_tx(&mut scenario, ADMIN);
        {
            let admin_cap = ts::take_from_sender<AdminCap>(&scenario);
            let mut config = ts::take_shared<AppConfig>(&scenario);
            
            config::set_version(&admin_cap, &mut config, 0);
            
            ts::return_to_sender(&scenario, admin_cap);
            ts::return_shared(config);
        };
        
        ts::end(scenario);
    }

    #[test]
    fun test_set_version_to_max_u64() {
        let mut scenario = ts::begin(ADMIN);
        
        // Initialize
        {
            config::init_for_testing(ts::ctx(&mut scenario));
        };
        
        // Set version to max u64
        ts::next_tx(&mut scenario, ADMIN);
        {
            let admin_cap = ts::take_from_sender<AdminCap>(&scenario);
            let mut config = ts::take_shared<AppConfig>(&scenario);
            
            config::set_version(&admin_cap, &mut config, 18446744073709551615);
            
            ts::return_to_sender(&scenario, admin_cap);
            ts::return_shared(config);
        };
        
        ts::end(scenario);
    }

    // ======== Test: Access Control ========

    #[test]
    #[expected_failure]
    fun test_non_admin_cannot_access_admin_cap() {
        let mut scenario = ts::begin(ADMIN);
        
        // Initialize (AdminCap goes to ADMIN)
        {
            config::init_for_testing(ts::ctx(&mut scenario));
        };
        
        // USER tries to access AdminCap (should fail)
        ts::next_tx(&mut scenario, USER);
        {
            let _admin_cap = ts::take_from_sender<AdminCap>(&scenario);
            // Should never reach here
            // 不要解構，直接 drop 或 return
            ts::return_to_sender(&scenario, _admin_cap);
        };
        ts::end(scenario);
    }

    #[test]
    fun test_admin_cap_ownership() {
        let mut scenario = ts::begin(ADMIN);
        
        // Initialize
        {
            config::init_for_testing(ts::ctx(&mut scenario));
        };
        
        // Verify ADMIN has AdminCap
        ts::next_tx(&mut scenario, ADMIN);
        {
            assert!(ts::has_most_recent_for_sender<AdminCap>(&scenario), 0);
        };
        
        // Verify USER does not have AdminCap
        ts::next_tx(&mut scenario, USER);
        {
            assert!(!ts::has_most_recent_for_sender<AdminCap>(&scenario), 1);
        };
        
        ts::end(scenario);
    }

    // ======== Test: Edge Cases ========

    #[test]
    fun test_config_is_shared_object() {
        let mut scenario = ts::begin(ADMIN);
        
        // Initialize
        {
            config::init_for_testing(ts::ctx(&mut scenario));
        };
        
        // USER can access shared AppConfig
        ts::next_tx(&mut scenario, USER);
        {
            assert!(ts::has_most_recent_shared<AppConfig>(), 0);
            let config = ts::take_shared<AppConfig>(&scenario);
            ts::return_shared(config);
        };
        
        ts::end(scenario);
    }

    #[test]
    fun test_multiple_users_check_version() {
        let mut scenario = ts::begin(ADMIN);
        
        // Initialize
        {
            config::init_for_testing(ts::ctx(&mut scenario));
        };
        
        // USER1 checks version
        ts::next_tx(&mut scenario, @0x1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            config::check_version(&config);
            ts::return_shared(config);
        };
        
        // USER2 checks version
        ts::next_tx(&mut scenario, @0x2);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            config::check_version(&config);
            ts::return_shared(config);
        };
        
        // USER3 checks version
        ts::next_tx(&mut scenario, @0x3);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            config::check_version(&config);
            ts::return_shared(config);
        };
        
        ts::end(scenario);
    }
}
