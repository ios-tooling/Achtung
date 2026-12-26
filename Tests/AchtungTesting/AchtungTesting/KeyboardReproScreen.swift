//
//  KeyboardReproScreen.swift
//  AchtungTesting
//
//  Shows alerts and toasts while the app's own text field has the keyboard.
//  Launch with `-keyboardRepro YES`; also `-alertStyle native`, `-launchAlerts YES`.
//

#if os(iOS)
import SwiftUI
import Achtung

	struct KeyboardReproScreen: View {
		@State private var text = ""
		@State private var sent: [String] = []
		@State private var pressed: [String] = []
		@State private var draft = ""
		@State private var saved = ""
		@State private var style = launchStyle

		var body: some View {
			VStack(alignment: .leading, spacing: 10) {
				TextField("Message", text: $text)
					.textFieldStyle(.roundedBorder)
					.autocorrectionDisabled()
					.onSubmit { sent.append(text) }
				Text("Sent: \(sent.joined(separator: ", "))")
				Text("Pressed: \(pressed.joined(separator: ", "))")
				Text("Saved: \(saved)")

				Picker("Style", selection: $style) {
					Text("Custom").tag(Achtung.AlertStyle.custom)
					Text("Native").tag(Achtung.AlertStyle.native)
				}
				.pickerStyle(.segmented)

				HStack {
					Button("One alert") { show("One", buttons: [.cancel { pressed.append("Cancel") }, .destructive(Text("Delete")) { pressed.append("Delete") }]) }
					Button("Field alert") { showFieldAlert() }
				}
				HStack {
					Button("Two alerts") {
						for title in ["First", "Second"] { show(title, buttons: [.ok { pressed.append(title) }]) }
					}
					Button("Toast") { Achtung.show(toast: .init("Repro toast", .custom, message: "Tap me while typing")) }
				}
				Spacer()
			}
			.buttonStyle(.bordered)
			.padding()
		}

		private func show(_ title: String, buttons: [Achtung.Button]) {
			Achtung.show(alert: .init(title, style: style, buttons: buttons))
		}

		private func showFieldAlert() {
			Achtung.show(alert: .init("Field", fieldText: $draft, fieldPlaceholder: "Name", style: style, buttons: [.cancel { pressed.append("Cancel") }, .ok(Text("Save")) {
				pressed.append("Save")
				saved = draft
			}]))
		}
	}

	/// Asked for straight after `setup()`, before there's a window to show them in.
	func showLaunchAlerts() {
		for title in ["Launch 1", "Launch 2"] { Achtung.show(alert: .init(title, style: launchStyle, buttons: [.ok()])) }
		Achtung.show(toast: .init("Launch toast", .custom))
	}

	private var launchStyle: Achtung.AlertStyle { UserDefaults.standard.string(forKey: "alertStyle") == "native" ? .native : .custom }
#endif
