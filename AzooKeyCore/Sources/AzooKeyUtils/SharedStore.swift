//
//  SharedStore.swift
//  azooKey
//
//  Created by ensan on 2020/11/20.
//  Copyright © 2020 ensan. All rights reserved.
//

import Foundation
import KeyboardViews
import SwiftUtils

public enum SharedStore {
    @MainActor public static let userDefaults = UserDefaults(suiteName: Self.appGroupKey)!
    public static let bundleName = "DevEn3.azooKey.keyboard"
    public static let appGroupKey: String = {
        // サイドロード時、署名ツールはApp GroupをTeam ID付きの名前に書き換える。
        // 書き換え後の名前の記録方法はツールや署名経路で異なるため、候補を順に挙げ、
        // 実際に共有コンテナが取得できる名前を採用する。
        var candidates: [String] = []
        // 1. Info.plistのALTAppGroups (AltStore系ツールが書き込む)
        if let groups = Bundle.main.object(forInfoDictionaryKey: "ALTAppGroups") as? [String] {
            candidates.append(contentsOf: groups)
        }
        // 2. 内蔵プロビジョニングプロファイルのapplication-groups
        candidates.append(contentsOf: provisionedAppGroups())
        // 3. Bundle ID末尾のTeam IDから推定する名前
        if let bundleID = Bundle.main.bundleIdentifier,
           let team = bundleID.split(separator: ".").last, team.count == 10 {
            candidates.append("group.com.azooKey.keyboard.\(team)")
        }
        // 4. 従来の名前 (通常のビルドはこちら)
        candidates.append("group.com.azooKey.keyboard")
        for candidate in candidates where FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: candidate) != nil {
            return candidate
        }
        return "group.com.azooKey.keyboard"
    }()

    /// 内蔵プロビジョニングプロファイル (embedded.mobileprovision) の
    /// Entitlementsに記載されたApp Groupの一覧を返す。無ければ空。
    /// プロファイル内のplistはXML形式なので、application-groupsの
    /// <array>内にある<string>を直接抜き出す。
    private static func provisionedAppGroups() -> [String] {
        var appBundleURL = Bundle.main.bundleURL
        if appBundleURL.pathExtension == "appex" {
            // 拡張からは本体アプリのバンドルを辿る
            appBundleURL = appBundleURL.deletingLastPathComponent().deletingLastPathComponent()
        }
        let profileURL = appBundleURL.appendingPathComponent("embedded.mobileprovision")
        guard let data = try? Data(contentsOf: profileURL),
              let text = String(data: data, encoding: .isoLatin1),
              let keyRange = text.range(of: "com.apple.security.application-groups"),
              let arrayStart = text.range(of: "<array>", range: keyRange.upperBound..<text.endIndex),
              let arrayEnd = text.range(of: "</array>", range: arrayStart.upperBound..<text.endIndex) else {
            return []
        }
        var groups: [String] = []
        var rest = text[arrayStart.upperBound..<arrayEnd.lowerBound]
        while let open = rest.range(of: "<string>"),
              let close = rest.range(of: "</string>", range: open.upperBound..<rest.endIndex) {
            groups.append(String(rest[open.upperBound..<close.lowerBound]))
            rest = rest[close.upperBound...]
        }
        return groups
    }

    private static var appVersionString: String? {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
    }
    private static let initialAppVersionKey = "InitialAppVersion"
    private static let lastAppVersionKey = "LastAppVersion"
    private static let resolvedKeyboardSizeVerticalKey = "ResolvedKeyboardSizeVertical"
    private static let resolvedKeyboardSizeHorizontalKey = "ResolvedKeyboardSizeHorizontal"

    private static func resolvedKeyboardSizeKey(
        orientation: KeyboardOrientation
    ) -> String {
        switch orientation {
        case .vertical:
            resolvedKeyboardSizeVerticalKey
        case .horizontal:
            resolvedKeyboardSizeHorizontalKey
        }
    }

    @MainActor
    public static func resolvedKeyboardSize(
        orientation: KeyboardOrientation,
        in defaults: UserDefaults? = nil
    ) -> CGSize? {
        let defaults = defaults ?? userDefaults
        guard let value = defaults.dictionary(
            forKey: resolvedKeyboardSizeKey(orientation: orientation)
        ),
        let width = value["width"] as? NSNumber,
        let height = value["height"] as? NSNumber,
        width.doubleValue.isFinite,
        height.doubleValue.isFinite,
        width.doubleValue > 0,
        height.doubleValue > 0 else {
            return nil
        }
        return CGSize(width: width.doubleValue, height: height.doubleValue)
    }

    @MainActor
    public static func setResolvedKeyboardSize(
        _ size: CGSize,
        orientation: KeyboardOrientation,
        in defaults: UserDefaults? = nil
    ) {
        guard size.width.isFinite, size.height.isFinite, size.width > 0, size.height > 0 else {
            return
        }
        let defaults = defaults ?? userDefaults
        let value: [String: Any] = ["width": size.width, "height": size.height]
        defaults.set(
            value,
            forKey: resolvedKeyboardSizeKey(orientation: orientation)
        )
    }

    public static var currentAppVersion: AppVersion? {
        if let appVersionString = appVersionString {
            return AppVersion(appVersionString)
        }
        return nil
    }
    // this value will be 1.7.1 at minimum
    @MainActor public static var initialAppVersion: AppVersion? {
        if let appVersionString = userDefaults.string(forKey: initialAppVersionKey) {
            return AppVersion(appVersionString)
        }
        return nil
    }

    // this value will be 2.0.0 at minimum
    @MainActor public static var lastAppVersion: AppVersion? {
        if let appVersionString = userDefaults.string(forKey: lastAppVersionKey) {
            return AppVersion(appVersionString)
        }
        return nil
    }

    @MainActor public static func setInitialAppVersion() {
        if initialAppVersion == nil, let appVersionString = appVersionString {
            SharedStore.userDefaults.set(appVersionString, forKey: initialAppVersionKey)
        }
    }

    @MainActor public static func setLastAppVersion() {
        if let appVersionString = appVersionString {
            SharedStore.userDefaults.set(appVersionString, forKey: lastAppVersionKey)
        }
    }

    public enum ShareThisWordOptions: String, Sendable {
        case 人・動物・会社などの名前
        case 場所・建物などの名前
        case 五段活用
    }

    public static func sendSharedWord(word: String, ruby: String, note: String? = nil, options: [ShareThisWordOptions]) async -> Bool {
        let url = URL(string: "https://docs.google.com/forms/d/e/1FAIpQLSceGtIHH8P-KbrB2ownprap3cUVVJegbhGekfz1xCiwPxBNfg/formResponse")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("no-cors", forHTTPHeaderField: "mode")
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

        let importanceKey = 1129894332 // 重要度、1~5
        let wordKey = 813756984  // 単語、文字列
        let rubyKey = 688013311  // ルビ、文字列
        let categoryKey = 2110887544 // 品詞
        let noteKey = 1136445695  // 備考

        var parameters = "entry.\(importanceKey)=3&entry.\(wordKey)=\(word)&entry.\(rubyKey)=\(ruby.isEmpty ? "読み記入なし" : ruby)"

        let note = (note ?? "備考記入なし") + "\n" + "アプリ内フォームから送信" + "\n" + "azooKeyのバージョン: \(SharedStore.appVersionString ?? "不明")"
        parameters += "&entry.\(noteKey)=\(note)"

        parameters += "&entry.\(categoryKey)=__other_option__"
        let categoryInfo = options.map {$0.rawValue}.joined(separator: "、")
        parameters += "&entry.\(categoryKey).other_option_response=\(categoryInfo.isEmpty ? "品詞記入無し" : categoryInfo)"
        request.httpBody = parameters
            .addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed)?
            .data(using: .utf8) ?? Data()
        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            debug("sendSharedWord response", parameters, response)
            return true
        } catch {
            debug("sendSharedWord error", error)
            return false
        }
    }
}
