//
//  AchtungTestingApp.swift
//  AchtungTesting
//
//  Created by Ben Gottlieb on 1/27/26.
//

import SwiftUI
import Achtung

@main
struct AchtungTestingApp: App {
	init() {
		if !UserDefaults.standard.bool(forKey: "skipAchtung") { Achtung.instance.setup() }
		#if os(iOS)
			if UserDefaults.standard.bool(forKey: "launchAlerts") { showLaunchAlerts() }
		#endif
	}
	
	var body: some Scene {
		WindowGroup {
			#if os(iOS)
				if UserDefaults.standard.bool(forKey: "chromeRepro") {
					ChromeReproScreen()
				} else if UserDefaults.standard.bool(forKey: "keyboardRepro") {
					KeyboardReproScreen()
				} else {
					ContentView()
				}
			#else
				ContentView()
			#endif
		}
	}
}
