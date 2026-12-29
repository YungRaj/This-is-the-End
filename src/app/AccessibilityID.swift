//
//  AccessibilityID.swift
//  This is the End
//

/// Shared accessibility identifiers used by both the app's UI controllers and `ThisIsTheEndUITests`.
public enum AccessibilityID {
    public enum MainMenu {
        public static let playButton = "main_play_button"
        public static let helpButton = "main_help_button"
        public static let settingsButton = "main_settings_button"
    }

    public enum HelpMenu {
        public static let backButton = "help_back_button"
        public static let contentPanel = "help_content_panel"
        public static func tab(_ index: Int) -> String { "help_tab_\(index)" }
    }

    public enum SettingsMenu {
        public static let backButton = "settings_back_button"
        public static let soundToggle = "settings_sound_toggle"
        public static let hapticsToggle = "settings_haptics_toggle"
        public static let difficultyToggle = "settings_difficulty_toggle"
        public static let gameCenterButton = "settings_game_center_button"
    }

    public enum SelectGame {
        public static let backButton = "select_game_back_button"
        public static let storeButton = "select_game_store_button"
    }

    public enum Store {
        public static let backButton = "store_back_button"
        public static let restoreButton = "store_restore_button"
        public static let coinBalance = "store_coin_balance"
        public static let scrollView = "store_scroll_view"
        public static let statusBanner = "store_status_banner"
        public static let watchAdCoinsButton = "store_watch_ad_coins"
        public static let adCloseButton = "store_ad_close_button"
        public static func tab(_ index: Int) -> String { "store_tab_\(index)" }
    }

    public enum InterruptMenu {
        public static let storeButton = "interrupt_store_button"
    }
}
