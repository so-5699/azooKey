import AzooKeyUtils
import KeyboardViews
import SwiftUI
import SwiftUIUtils

struct KeyboardFontSettingView: View {
    @State private var setting = SettingUpdater<KeyboardFontSetting>()

    var body: some View {
        Picker(selection: $setting.value) {
            Text("iOS標準")
                .tag(KeyboardFont.system)
            Text("LINE Seed JP")
                .tag(KeyboardFont.lineSeedJP)
        } label: {
            HStack {
                Text(KeyboardFontSetting.title)
                HelpAlertButton(title: KeyboardFontSetting.title, explanation: KeyboardFontSetting.explanation)
            }
        }
        .onAppear {
            setting.reload()
        }
    }
}
