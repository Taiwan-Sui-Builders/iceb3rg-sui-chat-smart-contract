module chat_platform::profile {
    use std::string::String;
    use sui::{
        clock::{Self, Clock},
        dynamic_field,
        package,
        display,
    };
    use chat_platform::config::{Self, AppConfig};
    use chat_platform::chat; 

    // ======== Error Code ========
    const ECustomIdAlreadyExists: u64 = 2000;

    // ======== Structs ========
    public struct PROFILE has drop {} // 

    public struct ProfileRegistry has key, store {
        id: UID,
    }

    public struct Profile has key, store {
        id: UID,
        owner: address,
        custom_id: String,
        display_name: String,
        avatar_blob_id: String,
        public_key: vector<u8>,
        chat_index_id: ID, // Reference to the UserChatIndex
        created_at: u64,
    }

    // Biometric key for future use
    public struct BioKey has copy, store, drop {
    }

    /// Social media key for future use
    public struct SocialKey has copy, store, drop {
        app_name: String
    }

    /* Add more keys as needed in the future */

    // ======= Main Functions ========
    /// Initialize the Profile Registry.
    fun init(otw: PROFILE, ctx: &mut TxContext) {
        let registry = ProfileRegistry {
            id: object::new(ctx),
        };

        let publisher = package::claim(otw, ctx);
        let keys = vector[
            b"name".to_string(),
            b"image_url".to_string(),
            b"created_at".to_string(),
        ];
        let values = vector[
            b"{display_name}".to_string(),
            b"https://aggregator.walrus-testnet.walrus.space/v1/{avatar_blob_id}".to_string(),
            b"{created_at}".to_string(),
        ];
        let mut display = display::new_with_fields<Profile>(&publisher, keys, values, ctx);
        display.update_version();

        transfer::share_object(registry); // Share the registry object
        transfer::public_transfer(display, ctx.sender());
        transfer::public_transfer(publisher, ctx.sender());
    }

    /// Create a new profile.
    #[allow(lint(public_entry))]
    public entry fun create_profile(
        config: &AppConfig,
        registry: &mut ProfileRegistry,
        custom_id: String,
        display_name: String,
        avatar_blob_id: String,
        public_key: vector<u8>,
        clock: &Clock,
        ctx: &mut TxContext
    ) {
        config::check_version(config);
        
        assert!(!dynamic_field::exists_(&registry.id, custom_id), ECustomIdAlreadyExists); // check uniqueness

        let sender = ctx.sender();
        dynamic_field::add(&mut registry.id, custom_id, sender);

        let chat_index_id = chat::create_user_chat_index(sender, ctx);

        let profile = Profile {
            id: object::new(ctx),
            owner: sender,
            custom_id,
            display_name,
            avatar_blob_id,
            public_key,
            chat_index_id,
            created_at: clock::timestamp_ms(clock),
        };

        transfer::transfer(profile, sender);
    }

    /// Update profile information.
    #[allow(lint(public_entry))]
    public entry fun update_profile(
        config: &AppConfig,
        profile: &mut Profile,
        display_name: Option<String>,      
        avatar_blob_id: Option<String>,    
        public_key: Option<vector<u8>>,   
        _ctx: &mut TxContext
    ) {
        config::check_version(config);
        
        if (option::is_some(&display_name)) {
            profile.display_name = option::destroy_some(display_name);
        };

        if (option::is_some(&avatar_blob_id)) {
            profile.avatar_blob_id = option::destroy_some(avatar_blob_id);
        };

        if (option::is_some(&public_key)) {
            profile.public_key = option::destroy_some(public_key);
        };
    }

    /// Set bio description in profile.
    #[allow(lint(public_entry))]
    public entry fun set_bio(
        config: &AppConfig,
        profile: &mut Profile,
        bioStr: String,
        _ctx: &mut TxContext
    ) {
        config::check_version(config);

        if (dynamic_field::exists_(&profile.id, BioKey {})) {
            let current_bio = dynamic_field::borrow_mut<BioKey, String>(&mut profile.id, BioKey {});
            *current_bio = bioStr; 
        } else {
            dynamic_field::add(&mut profile.id, BioKey {}, bioStr);
        }
    }

    /// Set social media link in profile.
    #[allow(lint(public_entry))]
    public entry fun set_social(
        config: &AppConfig,
        profile: &mut Profile,
        app_name: String,
        url: String,
        _ctx: &mut TxContext
    ) {
        config::check_version(config);

        let key = SocialKey { app_name };

        if(dynamic_field::exists_(&profile.id, key)) {
            let current_url = dynamic_field::borrow_mut<SocialKey, String>(&mut profile.id, key);
            *current_url = url; 
        } else {
            dynamic_field::add(&mut profile.id, key, url);
        }
    }

    /// Remove social media link in profile.
    #[allow(lint(public_entry))]
    public entry fun remove_social(
        config: &AppConfig,
        profile: &mut Profile,
        app_name: String,
        _ctx: &mut TxContext
    ) {
        config::check_version(config);
        
        let key = SocialKey { app_name };
        
        if (dynamic_field::exists_(&profile.id, key)) { // Only destroy if exists
            let _: String = dynamic_field::remove(&mut profile.id, key);
        };
    }

    /* Add more functions to set other dynamic fields in profile as needed in the future */ 
    
    /// Test Function
    #[test_only]
    public fun init_for_testing(ctx: &mut TxContext) {
        let otw = new_profile(ctx);
        init(otw, ctx);
    }
    #[test_only]
    fun new_profile(_ctx: &mut TxContext): PROFILE {
        PROFILE {}
    }
}