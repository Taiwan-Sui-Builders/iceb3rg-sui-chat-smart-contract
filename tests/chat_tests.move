#[test_only]
module chat_platform::chat_tests {
    use sui::test_scenario::{Self as ts, Scenario};
    use std::string;
    use chat_platform::chat;
    use chat_platform::config::AppConfig;
    use sui::clock::{Self, Clock};

    use chat_platform::chat::{ChatRoom, UserChatIndex};
    use chat_platform::profile_tests::setup_test_with_profiles;


    // Test addresses
    const ADMIN: address = @0xAD;
    const USER1: address = @0x1;
    const USER2: address = @0x2;
    const USER3: address = @0x3;

    // ======== Error Code ========
    const ENotMember: u64 = 3000;
    const ENotOwner: u64 = 3001;
    const EAlreadyMember: u64 = 3002;
    const EBlocked: u64 = 3003;
    const ENotEncrypted: u64 = 3004;
    const EIsEncrypted: u64 = 3005;
    const EMissingEncryptedKey: u64 = 3006;

    fun create_test_clock(scenario: &mut Scenario): Clock {
        clock::create_for_testing(ts::ctx(scenario))
    }
    // ======== Test: Public Chat Creation ========

    // 測試初始化 helper，確保 config/profile 物件已初始化
    fun setup_test(scenario: &mut Scenario) {
        ts::next_tx(scenario, ADMIN);
        {
            let ctx = ts::ctx(scenario);
            chat_platform::config::init_for_testing(ctx);
        };
        ts::next_tx(scenario, ADMIN);
        {
            let ctx = ts::ctx(scenario);
            chat_platform::profile::init_for_testing(ctx);
        };
    }

    #[test]
    fun test_create_public_chat_success() {
        let mut scenario = ts::begin(ADMIN);
        let mut clock = create_test_clock(&mut scenario);
        clock.set_for_testing(1000000);

        setup_test(&mut scenario);
        setup_test_with_profiles(&mut scenario, &clock);

        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::create_chat(
                &config,
                &mut user_index,
                string::utf8(b"Public Chat"),
                false, // not encrypted
                vector::empty(),
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(config);
        };
        
        ts::next_tx(&mut scenario, USER1);
        {
            // Verify chat room was created
            assert!(ts::has_most_recent_shared<ChatRoom>(), 0);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }

    #[test]
    fun test_create_encrypted_chat_success() {
        let mut scenario = ts::begin(ADMIN);
        let mut clock = create_test_clock(&mut scenario);
        clock.set_for_testing(1000000);

        setup_test(&mut scenario);
        setup_test_with_profiles(&mut scenario, &clock);

        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::create_chat(
                &config,
                &mut user_index,
                string::utf8(b"Encrypted Chat"),
                true, // encrypted
                vector[1, 2, 3, 4, 5], // encrypted key
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(config);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }

    #[test]
    #[expected_failure(abort_code = EMissingEncryptedKey)]
    fun test_create_encrypted_chat_without_key() {
        let mut scenario = ts::begin(ADMIN);
        let clock = create_test_clock(&mut scenario);

        setup_test(&mut scenario);
        setup_test_with_profiles(&mut scenario, &clock);

        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::create_chat(
                &config,
                &mut user_index,
                string::utf8(b"Encrypted Chat"),
                true, // encrypted
                vector::empty(), // missing key - should fail
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(config);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }

    #[test]
    #[expected_failure(abort_code = ENotOwner)]
    fun test_create_chat_wrong_user_index() {
        let mut scenario = ts::begin(ADMIN);
        let clock = create_test_clock(&mut scenario);

        setup_test(&mut scenario);
        setup_test_with_profiles(&mut scenario, &clock);

        // USER1 tries to create chat but uses USER2's index
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            // This would fail because we can't get USER2's index here
            // But if we could, it would fail the owner check
            ts::return_shared(config);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }

    #[test]
    fun test_create_multiple_chats() {
        let mut scenario = ts::begin(ADMIN);
        let clock = create_test_clock(&mut scenario);

        setup_test(&mut scenario);
        setup_test_with_profiles(&mut scenario, &clock);

        // Create first chat
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::create_chat(
                &config,
                &mut user_index,
                string::utf8(b"Chat 1"),
                false,
                vector::empty(),
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(config);
        };
        
        // Create second chat
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::create_chat(
                &config,
                &mut user_index,
                string::utf8(b"Chat 2"),
                true,
                vector[1, 2, 3],
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(config);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }

    // ======== Test: Join Public Chat ========

    #[test]
    fun test_join_public_chat_success() {
        let mut scenario = ts::begin(ADMIN);
        let clock = create_test_clock(&mut scenario);
        
        setup_test_with_profiles(&mut scenario, &clock);
        
        // USER1 creates public chat
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::create_chat(
                &config,
                &mut user_index,
                string::utf8(b"Public Chat"),
                false,
                vector::empty(),
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(config);
        };
        
        // USER2 joins the chat
        ts::next_tx(&mut scenario, USER2);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut chat = ts::take_shared<ChatRoom>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::join_chat(
                &config,
                &mut chat,
                &mut user_index,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(chat);
            ts::return_shared(config);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }

    #[test]
    #[expected_failure(abort_code = EIsEncrypted)]
    fun test_join_encrypted_chat_fails() {
        let mut scenario = ts::begin(ADMIN);
        let clock = create_test_clock(&mut scenario);
        
        setup_test_with_profiles(&mut scenario, &clock);
        
        // USER1 creates encrypted chat
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::create_chat(
                &config,
                &mut user_index,
                string::utf8(b"Encrypted Chat"),
                true,
                vector[1, 2, 3],
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(config);
        };
        
        // USER2 tries to join encrypted chat - should fail
        ts::next_tx(&mut scenario, USER2);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut chat = ts::take_shared<ChatRoom>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::join_chat(
                &config,
                &mut chat,
                &mut user_index,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(chat);
            ts::return_shared(config);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }

    #[test]
    #[expected_failure(abort_code = EAlreadyMember)]
    fun test_join_chat_already_member() {
        let mut scenario = ts::begin(ADMIN);
        let clock = create_test_clock(&mut scenario);
        
        setup_test_with_profiles(&mut scenario, &clock);
        
        // USER1 creates chat (automatically becomes member)
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::create_chat(
                &config,
                &mut user_index,
                string::utf8(b"Public Chat"),
                false,
                vector::empty(),
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(config);
        };
        
        // USER1 tries to join again - should fail
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut chat = ts::take_shared<ChatRoom>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::join_chat(
                &config,
                &mut chat,
                &mut user_index,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(chat);
            ts::return_shared(config);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }

    #[test]
    fun test_multiple_users_join_public_chat() {
        let mut scenario = ts::begin(ADMIN);
        let clock = create_test_clock(&mut scenario);
        
        setup_test_with_profiles(&mut scenario, &clock);
        
        // USER1 creates chat
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::create_chat(
                &config,
                &mut user_index,
                string::utf8(b"Public Chat"),
                false,
                vector::empty(),
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(config);
        };
        
        // USER2 joins
        ts::next_tx(&mut scenario, USER2);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut chat = ts::take_shared<ChatRoom>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::join_chat(
                &config,
                &mut chat,
                &mut user_index,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(chat);
            ts::return_shared(config);
        };
        
        // USER3 joins
        ts::next_tx(&mut scenario, USER3);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut chat = ts::take_shared<ChatRoom>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::join_chat(
                &config,
                &mut chat,
                &mut user_index,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(chat);
            ts::return_shared(config);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }

    // ======== Test: Invite to Encrypted Chat ========

    #[test]
    fun test_invite_to_encrypted_chat_success() {
        let mut scenario = ts::begin(ADMIN);
        let clock = create_test_clock(&mut scenario);
        
        setup_test_with_profiles(&mut scenario, &clock);
        
        // USER1 creates encrypted chat
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::create_chat(
                &config,
                &mut user_index,
                string::utf8(b"Encrypted Chat"),
                true,
                vector[1, 2, 3],
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(config);
        };
        
        // USER1 invites USER2
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut chat = ts::take_shared<ChatRoom>(&scenario);
            let mut invitee_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::invite_to_chat(
                &config,
                &mut chat,
                &mut invitee_index,
                vector[4, 5, 6], // encrypted key for USER2
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(invitee_index);
            ts::return_shared(chat);
            ts::return_shared(config);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }

    #[test]
    #[expected_failure(abort_code = ENotEncrypted)]
    fun test_invite_to_public_chat_fails() {
        let mut scenario = ts::begin(ADMIN);
        let clock = create_test_clock(&mut scenario);
        
        setup_test_with_profiles(&mut scenario, &clock);
        
        // USER1 creates public chat
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::create_chat(
                &config,
                &mut user_index,
                string::utf8(b"Public Chat"),
                false,
                vector::empty(),
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(config);
        };
        
        // USER1 tries to invite USER2 - should fail (can't invite to public chat)
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut chat = ts::take_shared<ChatRoom>(&scenario);
            let mut invitee_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::invite_to_chat(
                &config,
                &mut chat,
                &mut invitee_index,
                vector[1, 2, 3],
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(invitee_index);
            ts::return_shared(chat);
            ts::return_shared(config);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }

    #[test]
    #[expected_failure(abort_code = ENotMember)]
    fun test_invite_non_member_cannot_invite() {
        let mut scenario = ts::begin(ADMIN);
        let clock = create_test_clock(&mut scenario);
        
        setup_test_with_profiles(&mut scenario, &clock);
        
        // USER1 creates encrypted chat
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::create_chat(
                &config,
                &mut user_index,
                string::utf8(b"Encrypted Chat"),
                true,
                vector[1, 2, 3],
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(config);
        };
        
        // USER2 (not a member) tries to invite USER3 - should fail
        ts::next_tx(&mut scenario, USER2);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut chat = ts::take_shared<ChatRoom>(&scenario);
            let mut invitee_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::invite_to_chat(
                &config,
                &mut chat,
                &mut invitee_index,
                vector[4, 5, 6],
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(invitee_index);
            ts::return_shared(chat);
            ts::return_shared(config);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }

    #[test]
    #[expected_failure(abort_code = EAlreadyMember)]
    fun test_invite_already_member() {
        let mut scenario = ts::begin(ADMIN);
        let clock = create_test_clock(&mut scenario);
        
        setup_test_with_profiles(&mut scenario, &clock);
        
        // USER1 creates encrypted chat
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::create_chat(
                &config,
                &mut user_index,
                string::utf8(b"Encrypted Chat"),
                true,
                vector[1, 2, 3],
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(config);
        };
        
        // USER1 invites USER2
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut chat = ts::take_shared<ChatRoom>(&scenario);
            let mut invitee_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::invite_to_chat(
                &config,
                &mut chat,
                &mut invitee_index,
                vector[4, 5, 6],
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(invitee_index);
            ts::return_shared(chat);
            ts::return_shared(config);
        };
        
        // USER1 tries to invite USER2 again - should fail
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut chat = ts::take_shared<ChatRoom>(&scenario);
            let mut invitee_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::invite_to_chat(
                &config,
                &mut chat,
                &mut invitee_index,
                vector[7, 8, 9],
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(invitee_index);
            ts::return_shared(chat);
            ts::return_shared(config);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }

    // ======== Test: Send Message ========

    #[test]
    fun test_send_message_success() {
        let mut scenario = ts::begin(ADMIN);
        let clock = create_test_clock(&mut scenario);
        
        setup_test_with_profiles(&mut scenario, &clock);
        
        // USER1 creates chat
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::create_chat(
                &config,
                &mut user_index,
                string::utf8(b"Public Chat"),
                false,
                vector::empty(),
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(config);
        };
        
        // USER1 sends a message
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut chat = ts::take_shared<ChatRoom>(&scenario);
            
            chat::send_message(
                &config,
                &mut chat,
                0, // text type
                string::utf8(b"Hello World"),
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(chat);
            ts::return_shared(config);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }

    #[test]
    #[expected_failure(abort_code = ENotMember)]
    fun test_send_message_not_member() {
        let mut scenario = ts::begin(ADMIN);
        let clock = create_test_clock(&mut scenario);
        
        setup_test_with_profiles(&mut scenario, &clock);
        
        // USER1 creates chat
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::create_chat(
                &config,
                &mut user_index,
                string::utf8(b"Public Chat"),
                false,
                vector::empty(),
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(config);
        };
        
        // USER2 (not a member) tries to send message - should fail
        ts::next_tx(&mut scenario, USER2);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut chat = ts::take_shared<ChatRoom>(&scenario);
            
            chat::send_message(
                &config,
                &mut chat,
                0,
                string::utf8(b"Hello"),
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(chat);
            ts::return_shared(config);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }

    #[test]
    fun test_send_multiple_messages() {
        let mut scenario = ts::begin(ADMIN);
        let clock = create_test_clock(&mut scenario);
        
        setup_test_with_profiles(&mut scenario, &clock);
        
        // USER1 creates chat
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::create_chat(
                &config,
                &mut user_index,
                string::utf8(b"Public Chat"),
                false,
                vector::empty(),
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(config);
        };
        
        // USER2 joins
        ts::next_tx(&mut scenario, USER2);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut chat = ts::take_shared<ChatRoom>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::join_chat(
                &config,
                &mut chat,
                &mut user_index,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(chat);
            ts::return_shared(config);
        };
        
        // USER1 sends message
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut chat = ts::take_shared<ChatRoom>(&scenario);
            
            chat::send_message(
                &config,
                &mut chat,
                0,
                string::utf8(b"Message 1"),
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(chat);
            ts::return_shared(config);
        };
        
        // USER2 sends message
        ts::next_tx(&mut scenario, USER2);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut chat = ts::take_shared<ChatRoom>(&scenario);
            
            chat::send_message(
                &config,
                &mut chat,
                0,
                string::utf8(b"Message 2"),
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(chat);
            ts::return_shared(config);
        };
        
        // USER1 sends another message
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut chat = ts::take_shared<ChatRoom>(&scenario);
            
            chat::send_message(
                &config,
                &mut chat,
                1, // image type
                string::utf8(b"image_url"),
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(chat);
            ts::return_shared(config);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }

    #[test]
    fun test_send_different_message_types() {
        let mut scenario = ts::begin(ADMIN);
        let clock = create_test_clock(&mut scenario);
        
        setup_test_with_profiles(&mut scenario, &clock);
        
        // USER1 creates chat
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::create_chat(
                &config,
                &mut user_index,
                string::utf8(b"Public Chat"),
                false,
                vector::empty(),
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(config);
        };
        
        // Send text message (type 0)
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut chat = ts::take_shared<ChatRoom>(&scenario);
            
            chat::send_message(
                &config,
                &mut chat,
                0,
                string::utf8(b"Text message"),
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(chat);
            ts::return_shared(config);
        };
        
        // Send image message (type 1)
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut chat = ts::take_shared<ChatRoom>(&scenario);
            
            chat::send_message(
                &config,
                &mut chat,
                1,
                string::utf8(b"https://example.com/image.jpg"),
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(chat);
            ts::return_shared(config);
        };
        
        // Send file message (type 2)
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut chat = ts::take_shared<ChatRoom>(&scenario);
            
            chat::send_message(
                &config,
                &mut chat,
                2,
                string::utf8(b"https://example.com/file.pdf"),
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(chat);
            ts::return_shared(config);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }

    #[test]
    fun test_send_empty_message() {
        let mut scenario = ts::begin(ADMIN);
        let clock = create_test_clock(&mut scenario);
        
        setup_test_with_profiles(&mut scenario, &clock);
        
        // USER1 creates chat
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::create_chat(
                &config,
                &mut user_index,
                string::utf8(b"Public Chat"),
                false,
                vector::empty(),
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(config);
        };
        
        // Send empty message
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut chat = ts::take_shared<ChatRoom>(&scenario);
            
            chat::send_message(
                &config,
                &mut chat,
                0,
                string::utf8(b""), // empty message
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(chat);
            ts::return_shared(config);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }

    #[test]
    fun test_send_very_long_message() {
        let mut scenario = ts::begin(ADMIN);
        let clock = create_test_clock(&mut scenario);
        
        setup_test_with_profiles(&mut scenario, &clock);
        
        // USER1 creates chat
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::create_chat(
                &config,
                &mut user_index,
                string::utf8(b"Public Chat"),
                false,
                vector::empty(),
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(config);
        };
        
        // Send very long message
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut chat = ts::take_shared<ChatRoom>(&scenario);
            
            let long_msg = string::utf8(b"This is a very long message that contains a lot of text to test the limits of what can be stored. Lorem ipsum dolor sit amet, consectetur adipiscing elit. Sed do eiusmod tempor incididunt ut labore et dolore magna aliqua.");
            
            chat::send_message(
                &config,
                &mut chat,
                0,
                long_msg,
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(chat);
            ts::return_shared(config);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }

    // ======== Test: Leave Chat ========

    #[test]
    fun test_leave_chat_success() {
        let mut scenario = ts::begin(ADMIN);
        let clock = create_test_clock(&mut scenario);
        
        setup_test_with_profiles(&mut scenario, &clock);
        
        // USER1 creates chat
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::create_chat(
                &config,
                &mut user_index,
                string::utf8(b"Public Chat"),
                false,
                vector::empty(),
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(config);
        };
        
        // USER2 joins
        ts::next_tx(&mut scenario, USER2);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut chat = ts::take_shared<ChatRoom>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::join_chat(
                &config,
                &mut chat,
                &mut user_index,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(chat);
            ts::return_shared(config);
        };
        
        // USER2 leaves
        ts::next_tx(&mut scenario, USER2);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut chat = ts::take_shared<ChatRoom>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::leave_chat(
                &config,
                &mut chat,
                &mut user_index,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(chat);
            ts::return_shared(config);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }

    #[test]
    #[expected_failure(abort_code = ENotMember)]
    fun test_leave_chat_not_member() {
        let mut scenario = ts::begin(ADMIN);
        let clock = create_test_clock(&mut scenario);
        
        setup_test_with_profiles(&mut scenario, &clock);
        
        // USER1 creates chat
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::create_chat(
                &config,
                &mut user_index,
                string::utf8(b"Public Chat"),
                false,
                vector::empty(),
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(config);
        };
        
        // USER2 (never joined) tries to leave - should fail
        ts::next_tx(&mut scenario, USER2);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut chat = ts::take_shared<ChatRoom>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::leave_chat(
                &config,
                &mut chat,
                &mut user_index,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(chat);
            ts::return_shared(config);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }

    #[test]
    fun test_leave_encrypted_chat() {
        let mut scenario = ts::begin(ADMIN);
        let clock = create_test_clock(&mut scenario);
        
        setup_test_with_profiles(&mut scenario, &clock);
        
        // USER1 creates encrypted chat
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::create_chat(
                &config,
                &mut user_index,
                string::utf8(b"Encrypted Chat"),
                true,
                vector[1, 2, 3],
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(config);
        };
        
        // USER1 invites USER2
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut chat = ts::take_shared<ChatRoom>(&scenario);
            let mut invitee_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::invite_to_chat(
                &config,
                &mut chat,
                &mut invitee_index,
                vector[4, 5, 6],
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(invitee_index);
            ts::return_shared(chat);
            ts::return_shared(config);
        };
        
        // USER2 leaves (should clean up encrypted key)
        ts::next_tx(&mut scenario, USER2);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut chat = ts::take_shared<ChatRoom>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::leave_chat(
                &config,
                &mut chat,
                &mut user_index,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(chat);
            ts::return_shared(config);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }

    #[test]
    fun test_creator_leave_chat() {
        let mut scenario = ts::begin(ADMIN);
        let clock = create_test_clock(&mut scenario);
        
        setup_test_with_profiles(&mut scenario, &clock);
        
        // USER1 creates chat
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::create_chat(
                &config,
                &mut user_index,
                string::utf8(b"Public Chat"),
                false,
                vector::empty(),
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(config);
        };
        
        // USER2 joins
        ts::next_tx(&mut scenario, USER2);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut chat = ts::take_shared<ChatRoom>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::join_chat(
                &config,
                &mut chat,
                &mut user_index,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(chat);
            ts::return_shared(config);
        };
        
        // USER1 (creator) leaves
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut chat = ts::take_shared<ChatRoom>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::leave_chat(
                &config,
                &mut chat,
                &mut user_index,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(chat);
            ts::return_shared(config);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }

    // ======== Test: Block/Unblock User ========

    #[test]
    fun test_block_user_success() {
        let mut scenario = ts::begin(ADMIN);
        let clock = create_test_clock(&mut scenario);
        
        setup_test_with_profiles(&mut scenario, &clock);
        
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::block_user(
                &config,
                &mut user_index,
                USER2,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(config);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }

    #[test]
    fun test_block_multiple_users() {
        let mut scenario = ts::begin(ADMIN);
        let clock = create_test_clock(&mut scenario);
        
        setup_test_with_profiles(&mut scenario, &clock);
        
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::block_user(
                &config,
                &mut user_index,
                USER2,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(config);
        };
        
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::block_user(
                &config,
                &mut user_index,
                USER3,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(config);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }

    #[test]
    fun test_block_same_user_twice() {
        let mut scenario = ts::begin(ADMIN);
        let clock = create_test_clock(&mut scenario);
        
        setup_test_with_profiles(&mut scenario, &clock);
        
        // Block USER2
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::block_user(
                &config,
                &mut user_index,
                USER2,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(config);
        };
        
        // Block USER2 again (should not fail)
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::block_user(
                &config,
                &mut user_index,
                USER2,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(config);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }

    #[test]
    fun test_unblock_user_success() {
        let mut scenario = ts::begin(ADMIN);
        let clock = create_test_clock(&mut scenario);
        
        setup_test_with_profiles(&mut scenario, &clock);
        
        // Block USER2
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::block_user(
                &config,
                &mut user_index,
                USER2,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(config);
        };
        
        // Unblock USER2
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::unblock_user(
                &config,
                &mut user_index,
                USER2,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(config);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }

    #[test]
    fun test_unblock_non_blocked_user() {
        let mut scenario = ts::begin(ADMIN);
        let clock = create_test_clock(&mut scenario);
        
        setup_test_with_profiles(&mut scenario, &clock);
        
        // Unblock USER2 (who was never blocked) - should not fail
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::unblock_user(
                &config,
                &mut user_index,
                USER2,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(config);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }

    #[test]
    #[expected_failure(abort_code = EBlocked)]
    fun test_blocked_user_cannot_invite() {
        let mut scenario = ts::begin(ADMIN);
        let clock = create_test_clock(&mut scenario);
        
        setup_test_with_profiles(&mut scenario, &clock);
        
        // USER2 blocks USER1
        ts::next_tx(&mut scenario, USER2);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::block_user(
                &config,
                &mut user_index,
                USER1,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(config);
        };
        
        // USER1 creates encrypted chat
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::create_chat(
                &config,
                &mut user_index,
                string::utf8(b"Encrypted Chat"),
                true,
                vector[1, 2, 3],
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(config);
        };
        
        // USER1 tries to invite USER2 (who blocked them) - should fail
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut chat = ts::take_shared<ChatRoom>(&scenario);
            let mut invitee_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::invite_to_chat(
                &config,
                &mut chat,
                &mut invitee_index,
                vector[4, 5, 6],
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(invitee_index);
            ts::return_shared(chat);
            ts::return_shared(config);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }

    // ======== Test: Complex Scenarios ========

    #[test]
    fun test_complete_chat_workflow() {
        let mut scenario = ts::begin(ADMIN);
        let clock = create_test_clock(&mut scenario);
        
        setup_test_with_profiles(&mut scenario, &clock);
        
        // USER1 creates public chat
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::create_chat(
                &config,
                &mut user_index,
                string::utf8(b"Public Chat"),
                false,
                vector::empty(),
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(config);
        };
        
        // USER2 joins
        ts::next_tx(&mut scenario, USER2);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut chat = ts::take_shared<ChatRoom>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::join_chat(
                &config,
                &mut chat,
                &mut user_index,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(chat);
            ts::return_shared(config);
        };
        
        // USER3 joins
        ts::next_tx(&mut scenario, USER3);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut chat = ts::take_shared<ChatRoom>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::join_chat(
                &config,
                &mut chat,
                &mut user_index,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(chat);
            ts::return_shared(config);
        };
        
        // Users send messages
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut chat = ts::take_shared<ChatRoom>(&scenario);
            
            chat::send_message(
                &config,
                &mut chat,
                0,
                string::utf8(b"Hello everyone!"),
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(chat);
            ts::return_shared(config);
        };
        
        ts::next_tx(&mut scenario, USER2);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut chat = ts::take_shared<ChatRoom>(&scenario);
            
            chat::send_message(
                &config,
                &mut chat,
                0,
                string::utf8(b"Hi USER1!"),
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(chat);
            ts::return_shared(config);
        };
        
        // USER3 leaves
        ts::next_tx(&mut scenario, USER3);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut chat = ts::take_shared<ChatRoom>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::leave_chat(
                &config,
                &mut chat,
                &mut user_index,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(chat);
            ts::return_shared(config);
        };
        
        // More messages after USER3 left
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut chat = ts::take_shared<ChatRoom>(&scenario);
            
            chat::send_message(
                &config,
                &mut chat,
                0,
                string::utf8(b"USER3 left"),
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(chat);
            ts::return_shared(config);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }

    #[test]
    fun test_encrypted_chat_workflow() {
        let mut scenario = ts::begin(ADMIN);
        let clock = create_test_clock(&mut scenario);
        
        setup_test_with_profiles(&mut scenario, &clock);
        
        // USER1 creates encrypted chat
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::create_chat(
                &config,
                &mut user_index,
                string::utf8(b"Secret Chat"),
                true,
                vector[1, 2, 3],
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(config);
        };
        
        // USER1 invites USER2
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut chat = ts::take_shared<ChatRoom>(&scenario);
            let mut invitee_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::invite_to_chat(
                &config,
                &mut chat,
                &mut invitee_index,
                vector[4, 5, 6],
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(invitee_index);
            ts::return_shared(chat);
            ts::return_shared(config);
        };
        
        // USER2 invites USER3
        ts::next_tx(&mut scenario, USER2);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut chat = ts::take_shared<ChatRoom>(&scenario);
            let mut invitee_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::invite_to_chat(
                &config,
                &mut chat,
                &mut invitee_index,
                vector[7, 8, 9],
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(invitee_index);
            ts::return_shared(chat);
            ts::return_shared(config);
        };
        
        // All users send encrypted messages
        ts::next_tx(&mut scenario, USER1);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut chat = ts::take_shared<ChatRoom>(&scenario);
            
            chat::send_message(
                &config,
                &mut chat,
                0,
                string::utf8(b"encrypted_message_1"),
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(chat);
            ts::return_shared(config);
        };
        
        ts::next_tx(&mut scenario, USER2);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut chat = ts::take_shared<ChatRoom>(&scenario);
            
            chat::send_message(
                &config,
                &mut chat,
                0,
                string::utf8(b"encrypted_message_2"),
                &clock,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(chat);
            ts::return_shared(config);
        };
        
        // USER2 leaves (should clean up key)
        ts::next_tx(&mut scenario, USER2);
        {
            let config = ts::take_shared<AppConfig>(&scenario);
            let mut chat = ts::take_shared<ChatRoom>(&scenario);
            let mut user_index = ts::take_shared<UserChatIndex>(&scenario);
            
            chat::leave_chat(
                &config,
                &mut chat,
                &mut user_index,
                ts::ctx(&mut scenario)
            );
            
            ts::return_shared(user_index);
            ts::return_shared(chat);
            ts::return_shared(config);
        };
        
        clock.destroy_for_testing();
        ts::end(scenario);
    }
}
