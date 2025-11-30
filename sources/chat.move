module chat_platform::chat {
    use sui::vec_set::{Self, VecSet};
    use sui::clock::{Self, Clock};
    use std::string::{String};
    use sui::dynamic_field;
    use chat_platform::config::{Self, AppConfig};

    // ======== Error Code ========
    const ENotMember: u64 = 3000;
    const ENotOwner: u64 = 3001;
    const EAlreadyMember: u64 = 3002;
    const EBlocked: u64 = 3003;
    const ENotEncrypted: u64 = 3004;
    const EIsEncrypted: u64 = 3005;
    const EMissingEncryptedKey: u64 = 3006;

    // ======== Structures ========
    public struct ChatRoom has key, store { /// Shared Object: Represents a chat room.
        id: UID,
        name: String,
        creator: address,
        is_encrypted: bool,
        members: VecSet<address>,
        message_count: u64,
        created_at: u64,
    }

    public struct Message has store, copy, drop { // Message content (stored as dynamic field).
        sender: address,
        content_type: u8, // 0: Text, 1: Image, 2: File
        content: String,
        timestamp: u64,
    }
 
    public struct UserChatIndex has key, store { // Shared Object: Tracks which chats a user belongs to.
        id: UID,
        owner: address,
        chat_ids: vector<ID>,
        blocked: VecSet<address>,
    }

    // ======== Events ========
    public struct MessageSent has copy, drop {
        chat_id: ID,
        sender: address,
        message_index: u64,
        content_type: u8,
        timestamp: u64,
    }

    // ======== Functions ========
    public(package) fun create_user_chat_index(owner: address, ctx: &mut TxContext): ID { // Creates a UserChatIndex and shares it. Returns the ID for Profile to store.
        let id = object::new(ctx);
        let uid_id = object::uid_to_inner(&id);
        
        let index = UserChatIndex {
            id,
            owner,
            chat_ids: vector::empty(),
            blocked: vec_set::empty(),
        };
        
        transfer::share_object(index);
        uid_id
    }

    // --- Main Functions ---
    /// Creates a new chat room.
    #[allow(lint(public_entry))]
    public entry fun create_chat( 
        config: &AppConfig,
        user_index: &mut UserChatIndex,
        name: String,
        is_encrypted: bool,
        encrypted_key: vector<u8>,
        clock: &Clock,
        ctx: &mut TxContext
    ) {
        config::check_version(config);
        
        let sender = ctx.sender();
        assert!(user_index.owner == sender, ENotOwner);

        if (is_encrypted) { // Validation encryption
            assert!(vector::length(&encrypted_key) > 0, EMissingEncryptedKey);
        };

        let mut members = vec_set::empty();
        vec_set::insert(&mut members, sender); // Add creator as the first member
        
        let mut chat_room = ChatRoom { // Create the room
            id: object::new(ctx),
            name,
            creator: sender,
            is_encrypted,
            members,
            message_count: 0,
            created_at: clock::timestamp_ms(clock),
        };

        if (is_encrypted) { // Key: Address, Value: Encrypted Key (vector<u8>), if encrypted
            dynamic_field::add(&mut chat_room.id, sender, encrypted_key);
        };

        let chat_id = object::id(&chat_room);
        vector::push_back(&mut user_index.chat_ids, chat_id);

        transfer::share_object(chat_room);
    }

    /// Join a public chat.
    #[allow(lint(public_entry))]
    public entry fun join_chat( 
        config: &AppConfig,
        chat: &mut ChatRoom,
        user_index: &mut UserChatIndex,
        ctx: &mut TxContext
    ) {
        config::check_version(config);
        let sender = ctx.sender();

        assert!(!chat.is_encrypted, EIsEncrypted);
        assert!(user_index.owner == sender, ENotOwner);
        assert!(!vec_set::contains(&chat.members, &sender), EAlreadyMember);

        vec_set::insert(&mut chat.members, sender);
        vector::push_back(&mut user_index.chat_ids, object::uid_to_inner(&chat.id));
    }

    /// Invite a user to an encrypted chat.
    #[allow(lint(public_entry))]
    public entry fun invite_to_chat( 
        config: &AppConfig,
        chat: &mut ChatRoom,
        invitee_index: &mut UserChatIndex,
        encrypted_key_for_invitee: vector<u8>,
        ctx: &mut TxContext
    ) {
        config::check_version(config);
        let sender = ctx.sender();

        assert!(chat.is_encrypted, ENotEncrypted);
        assert!(vec_set::contains(&chat.members, &sender), ENotMember);
        
        let invitee = invitee_index.owner;
        assert!(!vec_set::contains(&invitee_index.blocked, &sender), EBlocked);
        assert!(!vec_set::contains(&chat.members, &invitee), EAlreadyMember);

        vec_set::insert(&mut chat.members, invitee); // Add invitee to chat members

        // Store the encrypted key for the invitee
        dynamic_field::add(&mut chat.id, invitee, encrypted_key_for_invitee);

        // Add chat ID to invitee's index (Shared object allows this!)
        vector::push_back(&mut invitee_index.chat_ids, object::uid_to_inner(&chat.id));
    }

    /// Invite a user to a public chat.
    #[allow(lint(public_entry))]
    public entry fun invite_to_public_chat (
        config: &AppConfig,
        chat: &mut ChatRoom,
        invitee_index: &mut UserChatIndex,
        ctx: &mut TxContext
    ) {
        config::check_version(config);
        let sender = ctx.sender();

        assert!(!chat.is_encrypted, EIsEncrypted);
        
        assert!(vec_set::contains(&chat.members, &sender), ENotMember);
        
        let invitee = invitee_index.owner;
        assert!(!vec_set::contains(&invitee_index.blocked, &sender), EBlocked);
        assert!(!vec_set::contains(&chat.members, &invitee), EAlreadyMember);

        vec_set::insert(&mut chat.members, invitee); // Add invitee to chat members

        // Add chat ID to invitee's index (Shared object allows this!)
        vector::push_back(&mut invitee_index.chat_ids, object::uid_to_inner(&chat.id));
    }

    /// Leave a chat room.
    #[allow(lint(public_entry))]
    public entry fun leave_chat(
        config: &AppConfig,
        chat: &mut ChatRoom,
        user_index: &mut UserChatIndex,
        ctx: &mut TxContext
    ) {
        config::check_version(config);
        let sender = ctx.sender();

        assert!(user_index.owner == sender, ENotOwner);
        assert!(vec_set::contains(&chat.members, &sender), ENotMember);

        // Remove from members
        vec_set::remove(&mut chat.members, &sender);

        // Remove from user index (Find and swap_remove)
        let chat_id = object::uid_to_inner(&chat.id);
        let (found, index) = vector::index_of(&user_index.chat_ids, &chat_id);
        if (found) {
            vector::swap_remove(&mut user_index.chat_ids, index);
        };

        // If encrypted, remove the key field to free storage
        if (chat.is_encrypted) {
            if (dynamic_field::exists_(&chat.id, sender)) {
                 let _: vector<u8> = dynamic_field::remove(&mut chat.id, sender);
            };
        };
    }

    /// Send a message.
    #[allow(lint(public_entry))]
    public entry fun send_message( 
        config: &AppConfig,
        chat: &mut ChatRoom,
        content_type: u8,
        content: String,
        clock: &Clock,
        ctx: &mut TxContext
    ) {
        config::check_version(config);
        let sender = ctx.sender();

        assert!(vec_set::contains(&chat.members, &sender), ENotMember);

        let msg = Message {
            sender,
            content_type,
            content,
            timestamp: clock::timestamp_ms(clock),
        };

        // Store message using sequence number as Dynamic Field Key
        dynamic_field::add(&mut chat.id, chat.message_count, msg);

        // Emit Event
        sui::event::emit(MessageSent {
            chat_id: object::uid_to_inner(&chat.id),
            sender,
            message_index: chat.message_count,
            content_type,
            timestamp: clock::timestamp_ms(clock),
        });

        chat.message_count = chat.message_count + 1;
    }

    /// Block a user.
    #[allow(lint(public_entry))]
    public entry fun block_user(
        config: &AppConfig,
        user_index: &mut UserChatIndex,
        target: address,
        ctx: &mut TxContext
    ) {
        config::check_version(config);
        let sender = ctx.sender();
        assert!(user_index.owner == sender, ENotOwner);
        
        if (!vec_set::contains(&user_index.blocked, &target)) {
            vec_set::insert(&mut user_index.blocked, target);
        };
    }

    /// Unblock a user.
    #[allow(lint(public_entry))]
    public entry fun unblock_user(
        config: &AppConfig,
        user_index: &mut UserChatIndex,
        target: address,
        ctx: &mut TxContext
    ) {
        config::check_version(config);
        let sender = ctx.sender();
        assert!(user_index.owner == sender, ENotOwner);

        if (vec_set::contains(&user_index.blocked, &target)) {
            vec_set::remove(&mut user_index.blocked, &target);
        };
    }
}