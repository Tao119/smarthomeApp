// DeviceResponse.swift
// Google Home API レスポンスモデル

import Foundation

struct DevicesResponse: Codable {
    let devices: [DeviceResponse]
}

struct DeviceResponse: Codable {
    let id: String
    let name: String
    let type: String
    let traits: [String]
    let roomHint: String?
}
