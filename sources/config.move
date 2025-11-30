module chat_platform::config {

    // ======== Error Codes ========
    const EWrongVersion: u64 = 1000; // Error: The version in the config does not match the package constant.

    // ======== Constants ========
    const VERSION: u64 = 1;

    // ======== Structures ========
    public struct AppConfig has key, store { // Shared Object: Application Configuration
        id: UID,
        version: u64,
    }

    public struct AdminCap has key, store { // Capability: Admin Capability
        id: UID,
    }

    // ======== Init Function ========
    fun init(ctx: &mut TxContext) {
        let admin_cap = AdminCap {
            id: object::new(ctx),
        };
        
        let config = AppConfig {
            id: object::new(ctx),
            version: VERSION,
        };

        transfer::transfer(admin_cap, ctx.sender());
        transfer::share_object(config);
    }

    /// Updates the protocol version. Only Admin can call this.
    #[allow(lint(public_entry))]
    public entry fun set_version(
        _: &AdminCap, 
        config: &mut AppConfig, 
        new_version: u64
    ) {
        config.version = new_version;
    }

    /// Checks if the version is correct. Called by other modules.
    public fun check_version(config: &AppConfig) {
        assert!(config.version == VERSION, EWrongVersion);
    }


    /// Test Function
    #[test_only]
    public entry fun init_for_testing(ctx: &mut TxContext) {
        init(ctx);
    }
}