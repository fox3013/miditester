//
//  Item.swift
//  miditester
//
//  Created by Fox Zhou on 24/9/25.
//

import Foundation
import SwiftData

@Model
final class Item {
    var timestamp: Date
    
    init(timestamp: Date) {
        self.timestamp = timestamp
    }
}
