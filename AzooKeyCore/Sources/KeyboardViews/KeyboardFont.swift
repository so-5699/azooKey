//
//  KeyboardFont.swift
//  KeyboardViews
//
//  キーと変換候補に使うフォントの選択肢。
//  同梱フォントは Keyboard 拡張のバンドル内の KeyboardFonts フォルダから読み込む。
//

import CoreText
import Foundation
import KeyboardThemes
import SwiftUI
import UIKit

public enum KeyboardFont: String, CaseIterable, Identifiable, Sendable {
    case system
    case lineSeedJP = "line-seed-jp"

    public var id: Self { self }

    /// 設定画面に出す名前（システムのときは nil）
    public var name: String? {
        switch self {
        case .system: nil
        case .lineSeedJP: "LINE Seed JP"
        }
    }

    /// フォントの PostScript 名（太さで切り替える）。システムのときは nil
    func postScriptName(for weight: ThemeFontWeight) -> String? {
        switch self {
        case .system:
            nil
        case .lineSeedJP:
            weight.rawValue >= ThemeFontWeight.semibold.rawValue ? "LINESeedJP-Bold" : "LINESeedJP-Regular"
        }
    }

    /// 同梱フォントの置き場所。アプリ本体とキーボード拡張の両方のプロセスから探す
    private static let directory: URL? = {
        let bundles = [
            Bundle.main.resourceURL,
            Bundle.main.builtInPlugInsURL?.appending(path: "Keyboard.appex", directoryHint: .isDirectory),
        ]
        return bundles
            .compactMap { $0?.appending(path: "KeyboardFonts", directoryHint: .isDirectory) }
            .first { FileManager.default.fileExists(atPath: $0.path(percentEncoded: false)) }
    }()

    /// 同梱フォントをこのプロセスに登録したかどうか（初回に一度だけ登録する）
    private static let didRegister: Bool = {
        guard let directory else {
            return false
        }
        var registered = false
        for name in ["LINESeedJP-Regular", "LINESeedJP-Bold"] {
            let url = directory.appending(path: name + ".ttf")
            if CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil) {
                registered = true
            }
        }
        return registered
    }()

    /// SwiftUI の Font（システムのとき、または登録できなかったときは nil）
    public func font(size: CGFloat, weight: ThemeFontWeight) -> Font? {
        guard let name = postScriptName(for: weight), Self.didRegister else {
            return nil
        }
        return Font.custom(name, size: size)
    }

    /// 計測用の UIFont（システムのとき、または登録できなかったときは nil）
    public func uiFont(size: CGFloat, weight: ThemeFontWeight) -> UIFont? {
        guard let name = postScriptName(for: weight), Self.didRegister else {
            return nil
        }
        return UIFont(name: name, size: size)
    }

    /// ライセンス文
    public static var licenseText: String? {
        directory.flatMap { try? String(contentsOf: $0.appending(path: "LICENSE.txt"), encoding: .utf8) }
    }
}
