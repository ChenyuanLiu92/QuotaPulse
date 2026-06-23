//
//  CodexBackendConfig.swift
//  QuotaPulse Watch App
//
//  Created by Codex on 2026/6/19.
//

import Foundation

enum CodexBackendConfig {
    static let backendURLKey = "codexBackendURL"
    static let bearerTokenKey = "codexBackendToken"
    static let tokenStore = KeychainTokenStore.shared

    static let defaultBaseURLString = "http://127.0.0.1:8787"
    static let defaultBearerToken = ""

    static var baseURLString: String {
        let storedValue = UserDefaults.standard.string(forKey: backendURLKey)
        return sanitized(storedValue, fallback: defaultBaseURLString)
    }

    static var baseURL: URL? {
        URL(string: baseURLString)
    }

    static var bearerToken: String {
        let keychainToken = sanitized(tokenStore.loadToken(), fallback: defaultBearerToken)
        if keychainToken.isEmpty == false {
            return keychainToken
        }

        let legacyToken = sanitized(UserDefaults.standard.string(forKey: bearerTokenKey), fallback: defaultBearerToken)
        if legacyToken.isEmpty == false {
            tokenStore.saveToken(legacyToken)
            UserDefaults.standard.removeObject(forKey: bearerTokenKey)
        }
        return legacyToken
    }

    static func resetDefaults() {
        UserDefaults.standard.removeObject(forKey: backendURLKey)
        UserDefaults.standard.removeObject(forKey: bearerTokenKey)
        tokenStore.clearToken()
    }

    private static func sanitized(_ value: String?, fallback: String) -> String {
        let trimmedValue = value?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmedValue.isEmpty ? fallback : trimmedValue
    }
}
