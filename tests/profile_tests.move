#[test_only]
module chat_platform::profile_tests {
    use sui::test_scenario::{Self as ts, Scenario};
    use sui::clock::{Self, Clock};
    use std::string::{Self};
    use chat_platform::profile::{Self, Profile, ProfileRegistry};
    use chat_platform::config::AppConfig;
    use chat_platform::config::init_for_testing;
    use chat_platform::profile::init_for_testing as profile_init_for_testing;

    // Test addresses
    const ADMIN: address = @0xAD;
    const USER1: address = @0x1;
    const USER2: address = @0x2;
    const USER3: address = @0x3;

    // Helper function to setup the test environment
    fun setup_test(): Scenario {
        let mut scenario = ts::begin(ADMIN);

        // 初始化 config
        ts::next_tx(&mut scenario, ADMIN);
        {
            let ctx = ts::ctx(&mut scenario);
            init_for_testing(ctx);
        };

        // 初始化 profile registry
        ts::next_tx(&mut scenario, ADMIN);
        {
            let ctx = ts::ctx(&mut scenario);
            profile_init_for_testing(ctx);
            // ProfileRegistry 已經 share 進 storage
        };

        scenario
    }

    // Helper function to create a clock
    fun create_test_clock(scenario: &mut Scenario): Clock {
        clock::create_for_testing(ts::ctx(scenario))
    }

    // Helper function to setup test environment with multiple profiles created
    // This is used by other test modules (e.g., chat_tests)
    public fun setup_test_with_profiles(scenario: &mut Scenario, clock: &Clock) {
        // Create profile for USER1
        ts::next_tx(scenario, USER1);
            setup_test(scenario);
        {
            let mut registry = ts::take_shared<ProfileRegistry>(scenario);
            let config = ts::take_shared<AppConfig>(scenario);
            
            profile::create_profile(
                &config,
                &mut registry,
                string::utf8(b"user1"),
                string::utf8(b"User One"),
                string::utf8(b"avatar1"),
                vector[1, 2, 3],
                clock,
                ts::ctx(scenario)
            );
            
            ts::return_shared(registry);
            ts::return_shared(config);
        };
        
        // Create profile for USER2
        ts::next_tx(scenario, USER2);
        {
            let mut registry = ts::take_shared<ProfileRegistry>(scenario);
            let config = ts::take_shared<AppConfig>(scenario);
            
            profile::create_profile(
                &config,
                &mut registry,
                string::utf8(b"user2"),
                string::utf8(b"User Two"),
                string::utf8(b"avatar2"),
                vector[4, 5, 6],
                clock,
                ts::ctx(scenario)
            );
            
            ts::return_shared(registry);
            ts::return_shared(config);
        };
        
        // Create profile for USER3
        ts::next_tx(scenario, USER3);
        {
            let mut registry = ts::take_shared<ProfileRegistry>(scenario);
            let config = ts::take_shared<AppConfig>(scenario);
            
            profile::create_profile(
                &config,
                &mut registry,
                string::utf8(b"user3"),
                string::utf8(b"User Three"),
                string::utf8(b"avatar3"),
                vector[7, 8, 9],
                clock,
                ts::ctx(scenario)
            );
            
            ts::return_shared(registry);
            ts::return_shared(config);
        };
    }

    // ======== Test: Profile Creation ========

    #[test]
    fun test_create_profile_success() {
        let mut scenario = setup_test();
        ts::next_tx(&mut scenario, USER1);
        
        let mut clock = create_test_clock(&mut scenario);
        clock.set_for_testing(1000000);
        
        {
            let mut registry = ts::take_shared<ProfileRegistry>(&scenario);
            let config = ts::take_shared<AppConfig>(&scenario);
            
            profile::create_profile(
                &config,
                &mut registry,
                string::utf8(b"user1"),
                string::utf8(b"User One"),
                string::utf8(b"avatar123"),
                vector[1, 2, 3, 4],
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(registry);
            ts::return_shared(config);
        };
        
        ts::next_tx(&mut scenario, USER1);
        {
            let profile = ts::take_from_sender<Profile>(&scenario);
            // Profile created successfully
            ts::return_to_sender(&scenario, profile);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }

    #[test]
    #[expected_failure]
    fun test_create_profile_duplicate_custom_id() {
        let mut scenario = setup_test();
        let clock = create_test_clock(&mut scenario);
        
        // USER1 creates profile with custom_id "user1"
        ts::next_tx(&mut scenario, USER1);
        {
            let mut registry = ts::take_shared<ProfileRegistry>(&scenario);
            let config = ts::take_shared<AppConfig>(&scenario);
            
            profile::create_profile(
                &config,
                &mut registry,
                string::utf8(b"user1"),
                string::utf8(b"User One"),
                string::utf8(b"avatar123"),
                vector[1, 2, 3],
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(registry);
            ts::return_shared(config);
        };
        
        // USER2 tries to create profile with same custom_id "user1"
        ts::next_tx(&mut scenario, USER2);
        {
            let mut registry = ts::take_shared<ProfileRegistry>(&scenario);
            let config = ts::take_shared<AppConfig>(&scenario);
            
            profile::create_profile(
                &config,
                &mut registry,
                string::utf8(b"user1"), // Same custom_id
                string::utf8(b"User Two"),
                string::utf8(b"avatar456"),
                vector[4, 5, 6],
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(registry);
            ts::return_shared(config);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }

    #[test]
    fun test_create_profile_with_empty_strings() {
        let mut scenario = setup_test();
        ts::next_tx(&mut scenario, USER1);
        
        let clock = create_test_clock(&mut scenario);
        
        {
            let mut registry = ts::take_shared<ProfileRegistry>(&scenario);
            let config = ts::take_shared<AppConfig>(&scenario);
            
            profile::create_profile(
                &config,
                &mut registry,
                string::utf8(b"user1"),
                string::utf8(b""), // Empty display name
                string::utf8(b""), // Empty avatar
                vector::empty(), // Empty public key
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(registry);
            ts::return_shared(config);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }

    #[test]
    fun test_create_profile_with_long_strings() {
        let mut scenario = setup_test();
        ts::next_tx(&mut scenario, USER1);
        
        let clock = create_test_clock(&mut scenario);
        
        {
            let mut registry = ts::take_shared<ProfileRegistry>(&scenario);
            let config = ts::take_shared<AppConfig>(&scenario);
            
            // Create very long strings
            let long_name = string::utf8(b"ThisIsAVeryLongDisplayNameThatExceedsMostReasonableLimitsForADisplayNameButShouldStillBeAccepted");
            let long_id = string::utf8(b"verylongcustomid1234567890");
            
            profile::create_profile(
                &config,
                &mut registry,
                long_id,
                long_name,
                string::utf8(b"avatar123"),
                vector[1, 2, 3, 4, 5, 6, 7, 8, 9, 10],
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(registry);
            ts::return_shared(config);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }

    #[test]
    fun test_create_profile_with_special_characters() {
        let mut scenario = setup_test();
        ts::next_tx(&mut scenario, USER1);
        
        let clock = create_test_clock(&mut scenario);
        
        {
            let mut registry = ts::take_shared<ProfileRegistry>(&scenario);
            let config = ts::take_shared<AppConfig>(&scenario);
            
            profile::create_profile(
                &config,
                &mut registry,
                string::utf8(b"user_1-2.3"),
                string::utf8(b"User @#$% Name!"),
                string::utf8(b"avatar_123-456"),
                vector[1, 2, 3],
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(registry);
            ts::return_shared(config);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }

    // ======== Test: Profile Update ========

    #[test]
    fun test_update_profile_success() {
        let mut scenario = setup_test();
        let clock = create_test_clock(&mut scenario);
        
        // Create profile
        ts::next_tx(&mut scenario, USER1);
        {
            let mut registry = ts::take_shared<ProfileRegistry>(&scenario);
            let config = ts::take_shared<AppConfig>(&scenario);
            
            profile::create_profile(
                &config,
                &mut registry,
                string::utf8(b"user1"),
                string::utf8(b"User One"),
                string::utf8(b"avatar123"),
                vector[1, 2, 3],
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(registry);
            ts::return_shared(config);
        };
        
        // Update profile
        ts::next_tx(&mut scenario, USER1);
        {
            let mut profile = ts::take_from_sender<Profile>(&scenario);
            let config = ts::take_shared<AppConfig>(&scenario);
            
            profile::update_profile(
                &config,
                &mut profile,
                string::utf8(b"Updated Name"),
                string::utf8(b"new_avatar456"),
                vector[4, 5, 6, 7],
                ts::ctx(&mut scenario)
            );
            
            // Profile updated successfully
            
            ts::return_to_sender(&scenario, profile);
            ts::return_shared(config);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }

    #[test]
    fun test_update_profile_multiple_times() {
        let mut scenario = setup_test();
        let clock = create_test_clock(&mut scenario);
        
        // Create profile
        ts::next_tx(&mut scenario, USER1);
        {
            let mut registry = ts::take_shared<ProfileRegistry>(&scenario);
            let config = ts::take_shared<AppConfig>(&scenario);
            
            profile::create_profile(
                &config,
                &mut registry,
                string::utf8(b"user1"),
                string::utf8(b"User One"),
                string::utf8(b"avatar1"),
                vector[1],
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(registry);
            ts::return_shared(config);
        };
        
        // Update 1
        ts::next_tx(&mut scenario, USER1);
        {
            let mut profile = ts::take_from_sender<Profile>(&scenario);
            let config = ts::take_shared<AppConfig>(&scenario);
            
            profile::update_profile(
                &config,
                &mut profile,
                string::utf8(b"Name2"),
                string::utf8(b"avatar2"),
                vector[2],
                ts::ctx(&mut scenario)
            );
            
            ts::return_to_sender(&scenario, profile);
            ts::return_shared(config);
        };
        
        // Update 2
        ts::next_tx(&mut scenario, USER1);
        {
            let mut profile = ts::take_from_sender<Profile>(&scenario);
            let config = ts::take_shared<AppConfig>(&scenario);
            
            profile::update_profile(
                &config,
                &mut profile,
                string::utf8(b"Name3"),
                string::utf8(b"avatar3"),
                vector[3],
                ts::ctx(&mut scenario)
            );
            
            // Profile updated successfully
            
            ts::return_to_sender(&scenario, profile);
            ts::return_shared(config);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }

    // ======== Test: Bio Functions ========

    #[test]
    fun test_set_bio_first_time() {
        let mut scenario = setup_test();
        let clock = create_test_clock(&mut scenario);
        
        // Create profile
        ts::next_tx(&mut scenario, USER1);
        {
            let mut registry = ts::take_shared<ProfileRegistry>(&scenario);
            let config = ts::take_shared<AppConfig>(&scenario);
            
            profile::create_profile(
                &config,
                &mut registry,
                string::utf8(b"user1"),
                string::utf8(b"User One"),
                string::utf8(b"avatar123"),
                vector[1, 2, 3],
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(registry);
            ts::return_shared(config);
        };
        
        // Set bio
        ts::next_tx(&mut scenario, USER1);
        {
            let mut profile = ts::take_from_sender<Profile>(&scenario);
            let config = ts::take_shared<AppConfig>(&scenario);
            
            profile::set_bio(
                &config,
                &mut profile,
                string::utf8(b"This is my bio"),
                ts::ctx(&mut scenario)
            );
            
            ts::return_to_sender(&scenario, profile);
            ts::return_shared(config);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }

    #[test]
    fun test_set_bio_update_existing() {
        let mut scenario = setup_test();
        let clock = create_test_clock(&mut scenario);
        
        // Create profile
        ts::next_tx(&mut scenario, USER1);
        {
            let mut registry = ts::take_shared<ProfileRegistry>(&scenario);
            let config = ts::take_shared<AppConfig>(&scenario);
            
            profile::create_profile(
                &config,
                &mut registry,
                string::utf8(b"user1"),
                string::utf8(b"User One"),
                string::utf8(b"avatar123"),
                vector[1, 2, 3],
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(registry);
            ts::return_shared(config);
        };
        
        // Set bio first time
        ts::next_tx(&mut scenario, USER1);
        {
            let mut profile = ts::take_from_sender<Profile>(&scenario);
            let config = ts::take_shared<AppConfig>(&scenario);
            
            profile::set_bio(
                &config,
                &mut profile,
                string::utf8(b"First bio"),
                ts::ctx(&mut scenario)
            );
            
            ts::return_to_sender(&scenario, profile);
            ts::return_shared(config);
        };
        
        // Update bio
        ts::next_tx(&mut scenario, USER1);
        {
            let mut profile = ts::take_from_sender<Profile>(&scenario);
            let config = ts::take_shared<AppConfig>(&scenario);
            
            profile::set_bio(
                &config,
                &mut profile,
                string::utf8(b"Updated bio"),
                ts::ctx(&mut scenario)
            );
            
            ts::return_to_sender(&scenario, profile);
            ts::return_shared(config);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }

    #[test]
    fun test_set_bio_empty() {
        let mut scenario = setup_test();
        let clock = create_test_clock(&mut scenario);
        
        // Create profile
        ts::next_tx(&mut scenario, USER1);
        {
            let mut registry = ts::take_shared<ProfileRegistry>(&scenario);
            let config = ts::take_shared<AppConfig>(&scenario);
            
            profile::create_profile(
                &config,
                &mut registry,
                string::utf8(b"user1"),
                string::utf8(b"User One"),
                string::utf8(b"avatar123"),
                vector[1, 2, 3],
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(registry);
            ts::return_shared(config);
        };
        
        // Set empty bio
        ts::next_tx(&mut scenario, USER1);
        {
            let mut profile = ts::take_from_sender<Profile>(&scenario);
            let config = ts::take_shared<AppConfig>(&scenario);
            
            profile::set_bio(
                &config,
                &mut profile,
                string::utf8(b""),
                ts::ctx(&mut scenario)
            );
            
            ts::return_to_sender(&scenario, profile);
            ts::return_shared(config);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }

    #[test]
    fun test_set_bio_very_long() {
        let mut scenario = setup_test();
        let clock = create_test_clock(&mut scenario);
        
        // Create profile
        ts::next_tx(&mut scenario, USER1);
        {
            let mut registry = ts::take_shared<ProfileRegistry>(&scenario);
            let config = ts::take_shared<AppConfig>(&scenario);
            
            profile::create_profile(
                &config,
                &mut registry,
                string::utf8(b"user1"),
                string::utf8(b"User One"),
                string::utf8(b"avatar123"),
                vector[1, 2, 3],
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(registry);
            ts::return_shared(config);
        };
        
        // Set very long bio
        ts::next_tx(&mut scenario, USER1);
        {
            let mut profile = ts::take_from_sender<Profile>(&scenario);
            let config = ts::take_shared<AppConfig>(&scenario);
            
            let long_bio = string::utf8(b"This is a very long bio that contains a lot of text to test the limits of what can be stored in a dynamic field. It should be able to handle quite a bit of text without any issues. Let's keep going and add more text to make sure everything works correctly with large amounts of data.");
            
            profile::set_bio(
                &config,
                &mut profile,
                long_bio,
                ts::ctx(&mut scenario)
            );
            
            ts::return_to_sender(&scenario, profile);
            ts::return_shared(config);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }

    // ======== Test: Social Media Functions ========

    #[test]
    fun test_set_social_first_time() {
        let mut scenario = setup_test();
        let clock = create_test_clock(&mut scenario);
        
        // Create profile
        ts::next_tx(&mut scenario, USER1);
        {
            let mut registry = ts::take_shared<ProfileRegistry>(&scenario);
            let config = ts::take_shared<AppConfig>(&scenario);
            
            profile::create_profile(
                &config,
                &mut registry,
                string::utf8(b"user1"),
                string::utf8(b"User One"),
                string::utf8(b"avatar123"),
                vector[1, 2, 3],
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(registry);
            ts::return_shared(config);
        };
        
        // Set social media
        ts::next_tx(&mut scenario, USER1);
        {
            let mut profile = ts::take_from_sender<Profile>(&scenario);
            let config = ts::take_shared<AppConfig>(&scenario);
            
            profile::set_social(
                &config,
                &mut profile,
                string::utf8(b"twitter"),
                string::utf8(b"https://twitter.com/user1"),
                ts::ctx(&mut scenario)
            );
            
            ts::return_to_sender(&scenario, profile);
            ts::return_shared(config);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }

    #[test]
    fun test_set_multiple_social_platforms() {
        let mut scenario = setup_test();
        let clock = create_test_clock(&mut scenario);
        
        // Create profile
        ts::next_tx(&mut scenario, USER1);
        {
            let mut registry = ts::take_shared<ProfileRegistry>(&scenario);
            let config = ts::take_shared<AppConfig>(&scenario);
            
            profile::create_profile(
                &config,
                &mut registry,
                string::utf8(b"user1"),
                string::utf8(b"User One"),
                string::utf8(b"avatar123"),
                vector[1, 2, 3],
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(registry);
            ts::return_shared(config);
        };
        
        // Set Twitter
        ts::next_tx(&mut scenario, USER1);
        {
            let mut profile = ts::take_from_sender<Profile>(&scenario);
            let config = ts::take_shared<AppConfig>(&scenario);
            
            profile::set_social(
                &config,
                &mut profile,
                string::utf8(b"twitter"),
                string::utf8(b"https://twitter.com/user1"),
                ts::ctx(&mut scenario)
            );
            
            ts::return_to_sender(&scenario, profile);
            ts::return_shared(config);
        };
        
        // Set GitHub
        ts::next_tx(&mut scenario, USER1);
        {
            let mut profile = ts::take_from_sender<Profile>(&scenario);
            let config = ts::take_shared<AppConfig>(&scenario);
            
            profile::set_social(
                &config,
                &mut profile,
                string::utf8(b"github"),
                string::utf8(b"https://github.com/user1"),
                ts::ctx(&mut scenario)
            );
            
            ts::return_to_sender(&scenario, profile);
            ts::return_shared(config);
        };
        
        // Set LinkedIn
        ts::next_tx(&mut scenario, USER1);
        {
            let mut profile = ts::take_from_sender<Profile>(&scenario);
            let config = ts::take_shared<AppConfig>(&scenario);
            
            profile::set_social(
                &config,
                &mut profile,
                string::utf8(b"linkedin"),
                string::utf8(b"https://linkedin.com/in/user1"),
                ts::ctx(&mut scenario)
            );
            
            ts::return_to_sender(&scenario, profile);
            ts::return_shared(config);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }

    #[test]
    fun test_update_existing_social() {
        let mut scenario = setup_test();
        let clock = create_test_clock(&mut scenario);
        
        // Create profile
        ts::next_tx(&mut scenario, USER1);
        {
            let mut registry = ts::take_shared<ProfileRegistry>(&scenario);
            let config = ts::take_shared<AppConfig>(&scenario);
            
            profile::create_profile(
                &config,
                &mut registry,
                string::utf8(b"user1"),
                string::utf8(b"User One"),
                string::utf8(b"avatar123"),
                vector[1, 2, 3],
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(registry);
            ts::return_shared(config);
        };
        
        // Set initial social
        ts::next_tx(&mut scenario, USER1);
        {
            let mut profile = ts::take_from_sender<Profile>(&scenario);
            let config = ts::take_shared<AppConfig>(&scenario);
            
            profile::set_social(
                &config,
                &mut profile,
                string::utf8(b"twitter"),
                string::utf8(b"https://twitter.com/olduser"),
                ts::ctx(&mut scenario)
            );
            
            ts::return_to_sender(&scenario, profile);
            ts::return_shared(config);
        };
        
        // Update social
        ts::next_tx(&mut scenario, USER1);
        {
            let mut profile = ts::take_from_sender<Profile>(&scenario);
            let config = ts::take_shared<AppConfig>(&scenario);
            
            profile::set_social(
                &config,
                &mut profile,
                string::utf8(b"twitter"),
                string::utf8(b"https://twitter.com/newuser"),
                ts::ctx(&mut scenario)
            );
            
            ts::return_to_sender(&scenario, profile);
            ts::return_shared(config);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }

    #[test]
    fun test_remove_social_existing() {
        let mut scenario = setup_test();
        let clock = create_test_clock(&mut scenario);
        
        // Create profile
        ts::next_tx(&mut scenario, USER1);
        {
            let mut registry = ts::take_shared<ProfileRegistry>(&scenario);
            let config = ts::take_shared<AppConfig>(&scenario);
            
            profile::create_profile(
                &config,
                &mut registry,
                string::utf8(b"user1"),
                string::utf8(b"User One"),
                string::utf8(b"avatar123"),
                vector[1, 2, 3],
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(registry);
            ts::return_shared(config);
        };
        
        // Set social
        ts::next_tx(&mut scenario, USER1);
        {
            let mut profile = ts::take_from_sender<Profile>(&scenario);
            let config = ts::take_shared<AppConfig>(&scenario);
            
            profile::set_social(
                &config,
                &mut profile,
                string::utf8(b"twitter"),
                string::utf8(b"https://twitter.com/user1"),
                ts::ctx(&mut scenario)
            );
            
            ts::return_to_sender(&scenario, profile);
            ts::return_shared(config);
        };
        
        // Remove social
        ts::next_tx(&mut scenario, USER1);
        {
            let mut profile = ts::take_from_sender<Profile>(&scenario);
            let config = ts::take_shared<AppConfig>(&scenario);
            
            profile::remove_social(
                &config,
                &mut profile,
                string::utf8(b"twitter"),
                ts::ctx(&mut scenario)
            );
            
            ts::return_to_sender(&scenario, profile);
            ts::return_shared(config);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }

    #[test]
    fun test_remove_social_non_existing() {
        let mut scenario = setup_test();
        let clock = create_test_clock(&mut scenario);
        
        // Create profile
        ts::next_tx(&mut scenario, USER1);
        {
            let mut registry = ts::take_shared<ProfileRegistry>(&scenario);
            let config = ts::take_shared<AppConfig>(&scenario);
            
            profile::create_profile(
                &config,
                &mut registry,
                string::utf8(b"user1"),
                string::utf8(b"User One"),
                string::utf8(b"avatar123"),
                vector[1, 2, 3],
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(registry);
            ts::return_shared(config);
        };
        
        // Try to remove non-existing social (should not fail)
        ts::next_tx(&mut scenario, USER1);
        {
            let mut profile = ts::take_from_sender<Profile>(&scenario);
            let config = ts::take_shared<AppConfig>(&scenario);
            
            profile::remove_social(
                &config,
                &mut profile,
                string::utf8(b"twitter"),
                ts::ctx(&mut scenario)
            );
            
            ts::return_to_sender(&scenario, profile);
            ts::return_shared(config);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }

    #[test]
    fun test_remove_social_after_multiple_sets() {
        let mut scenario = setup_test();
        let clock = create_test_clock(&mut scenario);
        
        // Create profile
        ts::next_tx(&mut scenario, USER1);
        {
            let mut registry = ts::take_shared<ProfileRegistry>(&scenario);
            let config = ts::take_shared<AppConfig>(&scenario);
            
            profile::create_profile(
                &config,
                &mut registry,
                string::utf8(b"user1"),
                string::utf8(b"User One"),
                string::utf8(b"avatar123"),
                vector[1, 2, 3],
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(registry);
            ts::return_shared(config);
        };
        
        // Set multiple socials
        ts::next_tx(&mut scenario, USER1);
        {
            let mut profile = ts::take_from_sender<Profile>(&scenario);
            let config = ts::take_shared<AppConfig>(&scenario);
        
            profile::set_social(
                &config,
                &mut profile,
                string::utf8(b"twitter"),
                string::utf8(b"https://twitter.com/user1"),
                ts::ctx(&mut scenario)
            );
            
            ts::return_to_sender(&scenario, profile);
            ts::return_shared(config);
        };
        
        ts::next_tx(&mut scenario, USER1);
        {
            let mut profile = ts::take_from_sender<Profile>(&scenario);
            let config = ts::take_shared<AppConfig>(&scenario);
            
            profile::set_social(
                &config,
                &mut profile,
                string::utf8(b"github"),
                string::utf8(b"https://github.com/user1"),
                ts::ctx(&mut scenario)
            );
            
            ts::return_to_sender(&scenario, profile);
            ts::return_shared(config);
        };
        
        // Remove only twitter
        ts::next_tx(&mut scenario, USER1);
        {
            let mut profile = ts::take_from_sender<Profile>(&scenario);
            let config = ts::take_shared<AppConfig>(&scenario);
            
            profile::remove_social(
                &config,
                &mut profile,
                string::utf8(b"twitter"),
                ts::ctx(&mut scenario)
            );
            
            ts::return_to_sender(&scenario, profile);
            ts::return_shared(config);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }

    // ======== Test: Edge Cases ========

    #[test]
    fun test_multiple_users_create_profiles() {
        let mut scenario = setup_test();
        let clock = create_test_clock(&mut scenario);
        setup_test_with_profiles(&mut scenario, &clock);
        // ...existing code...
        clock.destroy_for_testing();
        ts::end(scenario);
    }

    #[test]
    fun test_profile_complete_workflow() {
        let mut scenario = setup_test();
        let clock = create_test_clock(&mut scenario);
        
        // Create profile
        ts::next_tx(&mut scenario, USER1);
        {
            let mut registry = ts::take_shared<ProfileRegistry>(&scenario);
            let config = ts::take_shared<AppConfig>(&scenario);
            
            profile::create_profile(
                &config,
                &mut registry,
                string::utf8(b"user1"),
                string::utf8(b"User One"),
                string::utf8(b"avatar123"),
                vector[1, 2, 3],
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(registry);
            ts::return_shared(config);
        };
        
        // Update profile
        ts::next_tx(&mut scenario, USER1);
        {
            let mut profile = ts::take_from_sender<Profile>(&scenario);
            let config = ts::take_shared<AppConfig>(&scenario);
            
            profile::update_profile(
                &config,
                &mut profile,
                string::utf8(b"Updated Name"),
                string::utf8(b"new_avatar"),
                vector[4, 5, 6],
                ts::ctx(&mut scenario)
            );
            
            ts::return_to_sender(&scenario, profile);
            ts::return_shared(config);
        };
        
        // Set bio
        ts::next_tx(&mut scenario, USER1);
        {
            let mut profile = ts::take_from_sender<Profile>(&scenario);
            let config = ts::take_shared<AppConfig>(&scenario);
            
            profile::set_bio(
                &config,
                &mut profile,
                string::utf8(b"My awesome bio"),
                ts::ctx(&mut scenario)
            );
            
            ts::return_to_sender(&scenario, profile);
            ts::return_shared(config);
        };
        
        // Add multiple social media
        ts::next_tx(&mut scenario, USER1);
        {
            let mut profile = ts::take_from_sender<Profile>(&scenario);
            let config = ts::take_shared<AppConfig>(&scenario);
            
            profile::set_social(
                &config,
                &mut profile,
                string::utf8(b"twitter"),
                string::utf8(b"https://twitter.com/user1"),
                ts::ctx(&mut scenario)
            );
            
            ts::return_to_sender(&scenario, profile);
            ts::return_shared(config);
        };
        
        ts::next_tx(&mut scenario, USER1);
        {
            let mut profile = ts::take_from_sender<Profile>(&scenario);
            let config = ts::take_shared<AppConfig>(&scenario);
            
            profile::set_social(
                &config,
                &mut profile,
                string::utf8(b"github"),
                string::utf8(b"https://github.com/user1"),
                ts::ctx(&mut scenario)
            );
            
            ts::return_to_sender(&scenario, profile);
            ts::return_shared(config);
        };
        
        // Update bio
        ts::next_tx(&mut scenario, USER1);
        {
            let mut profile = ts::take_from_sender<Profile>(&scenario);
            let config = ts::take_shared<AppConfig>(&scenario);
            
            profile::set_bio(
                &config,
                &mut profile,
                string::utf8(b"Updated bio"),
                ts::ctx(&mut scenario)
            );
            
            ts::return_to_sender(&scenario, profile);
            ts::return_shared(config);
        };
        
        // Remove one social
        ts::next_tx(&mut scenario, USER1);
        {
            let mut profile = ts::take_from_sender<Profile>(&scenario);
            let config = ts::take_shared<AppConfig>(&scenario);
            
            profile::remove_social(
                &config,
                &mut profile,
                string::utf8(b"twitter"),
                ts::ctx(&mut scenario)
            );
            
            ts::return_to_sender(&scenario, profile);
            ts::return_shared(config);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }
}
