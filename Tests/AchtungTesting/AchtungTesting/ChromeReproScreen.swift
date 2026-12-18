//
//  ChromeReproScreen.swift
//  AchtungTesting
//
//  Hides the status bar and home indicator with Achtung set up.
//  Launch with `-chromeRepro YES`; also `-hideChrome YES`, `-skipAchtung YES`,
//  `-toggleChromeAfter <s>`, `-showAlertAfter <s>`, `-showToastAfter <s>`.
//

#if os(iOS)
import SwiftUI
import Achtung

	struct ChromeReproScreen: View {
		@State private var hideChrome = UserDefaults.standard.bool(forKey: "hideChrome")
		@State private var taps = 0

		var body: some View {
			// the controls are in both columns, so they're on screen whichever one a device shows
			NavigationSplitView {
				List {
					Controls(hideChrome: $hideChrome, taps: $taps)
					ForEach(1..<4) { Text("Sidebar row \($0)") }
				}
				.navigationTitle("Sidebar")
			} detail: {
				Form { Controls(hideChrome: $hideChrome, taps: $taps) }
					.navigationTitle("Detail")
			}
			.statusBarHidden(hideChrome)
			.persistentSystemOverlays(hideChrome ? .hidden : .automatic)
			.task { await runScheduledActions() }
		}

		private func runScheduledActions() async {
			let defaults = UserDefaults.standard
			let actions: [(String, () -> Void)] = [("toggleChromeAfter", { hideChrome.toggle() }), ("showAlertAfter", showAlert), ("showToastAfter", showToast)]
			let scheduled = actions.compactMap { key, action in defaults.object(forKey: key) == nil ? nil : (defaults.double(forKey: key), action) }.sorted { $0.0 < $1.0 }
			var elapsed = 0.0
			for (delay, action) in scheduled {
				try? await Task.sleep(nanoseconds: UInt64((delay - elapsed) * 1_000_000_000))
				elapsed = delay
				action()
			}
		}
	}

		private struct Controls: View {
			@Binding var hideChrome: Bool
			@Binding var taps: Int

			var body: some View {
				Section {
					Toggle("Hide status bar & home indicator", isOn: $hideChrome)
					Button("Taps: \(taps)") { taps += 1 }
					Button("Show Achtung alert") { showAlert() }
					Button("Show Achtung toast") { showToast() }
				}
			}
		}

		private func showAlert() { Achtung.instance.show(alert: .init("Repro alert", message: Text("Dismiss me"), buttons: [.ok()])) }

		private func showToast() { Achtung.instance.show(toast: .init("Repro toast", message: "Goes away on its own")) }
#endif
