//
// DataImageProviderBox.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Jan 26, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
import Synchronization

extension Image {

    /// A provider that specifies the data of the image.
    class DataImageProviderBox {

        /// The data of the image.
        let data: Data

        /// The decoded pixels, made on first use.
        private let decoded = Mutex<GraphicsImage?>(nil)

        /// The image, decoding the data once.
        var image: GraphicsImage {
            decoded.withLock { slot in
                if let slot { return slot }
                let image = ImageDecoder.decode(data)
                slot = image
                return image
            }
        }

        /// Initializes a new data image provider.
        /// 
        /// - Parameters:
        ///   - data: The data of the image.
        init(data: Data) {
            self.data = data
        }
    }
}