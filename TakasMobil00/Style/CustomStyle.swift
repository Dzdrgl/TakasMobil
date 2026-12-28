//
//  CustomStyle.swift
//  TakasMobil00
//
//  Created by Adem Dizdaroğlu on 7/10/23.
//

import Foundation
import SwiftUI

struct MyTextFieldStyle: TextFieldStyle {
    func _body(configuration: TextField<Self._Label>) -> some View {
        configuration
            .padding(10)
            .background(Color.black.opacity(0.4))
            .foregroundStyle(Color.black)
            .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}

struct BackgroundRadial {
    static var gradient: RadialGradient {
        return RadialGradient(gradient: Gradient(colors: [.blue, .green]), center: .top, startRadius: 0, endRadius: 400)
    }
}
