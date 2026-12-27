//
//  AchtungView.swift
//
//
//  Created by ben on 8/13/20.
//

#if canImport(Combine)

import SwiftUI
import Combine

@available(macOS 10.15, iOS 13.0, *)
@MainActor public class Achtung: ObservableObject {
	public static let instance = Achtung()
#if os(iOS) || os(visionOS)
	var hostWindow: HostWindow?
#endif
	var toasts: [Toast] = []
	var isSettingUp = false
	private var actionsAfterSetup: [@MainActor () -> Void] = []
	var nextToastTimer: Timer?
	var dismissToastTimer: Timer?
	var lastToast: Toast?
	var lastToastTime: Date?
	@Published var currentToast: Toast?
	@Published var pendingAlerts: [Achtung.Alert] = [] {
		willSet {
			#if os(macOS)
				updateAlertHosts(for: newValue)
			#endif
		}
		didSet {
			#if os(iOS) || os(visionOS)
				hostWindow?.isAlertVisible = !pendingAlerts.isEmpty
				if pendingAlerts.isEmpty { hideHostWindowWhenIdle() }
			#endif
		}
	}
	
	
	@Published public var configuration = Configuration()
	@Published public internal(set) var recordedErrors: [RecordedError] = []
	
	/// Async version - handles an error with filtering
	@MainActor public func handle(_ error: Error, level: ErrorLevel? = nil, title: String? = nil) async {
		var displayed = error
		
		switch configuration.filterError(error) {
		case .ignore: return
		case .log:
			await Self.recordError(error, title: title)
			print("Achtung recorded: \(error)")
			return
			
		case .display: break
		case .replace(let err): displayed = err
		}
		
		await Self.recordError(displayed, title: title)
		await Self.showRecorded(displayed, level: level ?? .testing, title: title)
	}
	
	/// Non-async wrapper
	public func handle(_ error: Error, level: ErrorLevel? = nil, title: String? = nil) {
		Task { @MainActor in
			await handle(error, level: level, title: title)
		}
	}

	@available(macOS 13, iOS 16, watchOS 9, *)
	@MainActor public func handle(_ error: Error, level: ErrorLevel? = nil, title: LocalizedStringResource) async {
		await handle(error, level: level, title: String(localized: title))
	}

	@available(macOS 13, iOS 16, watchOS 9, *)
	public func handle(_ error: Error, level: ErrorLevel? = nil, title: LocalizedStringResource) {
		handle(error, level: level, title: String(localized: title))
	}

	private init() { }
	
	public func load(configuration: Configuration) {
		self.configuration = configuration
	}
	
#if os(macOS)
	public func setup() { }
	var isSetup: Bool { true }
#else
	public func setup(in scene: UIWindowScene? = nil) {
		if let scene = scene {
			self.add(toScene: scene)
		} else {
			isSettingUp = true
			Task {
				if #available(iOS 16.0, *) {
					await AchtungNotifications.instance.setup()
				}
				try await Task.sleep(nanoseconds: 500_000_000)
				await MainActor.run {
					self.add(toScene: nil)
					self.isSettingUp = false
					let actions = self.actionsAfterSetup
					self.actionsAfterSetup = []
					actions.forEach { $0() }
				}
			}
		}
	}
#endif

	/// Runs `action` now or, during setup, once there's a window to show things in. The actions are
	/// run from a list as suspended tasks aren't sure to resume in the order they were resumed.
	func afterSetup(_ action: @escaping @MainActor () -> Void) async {
		guard isSettingUp else { return action() }
		await withCheckedContinuation { continuation in
			actionsAfterSetup.append {
				action()
				continuation.resume()
			}
		}
	}
	
	func clearDismissTimer() {
		dismissToastTimer?.invalidate()
		dismissToastTimer = nil
	}
	
	func showNextToast() {
		if let next = toasts.first {
			#if os(macOS)
				openToastWindow(for: next)
			#endif
			withAnimation(.easeOut(duration: Achtung.showToastDuration)) {
				self.currentToast = next
			}
			
			dismissToastTimer = Timer.scheduledTimer(withTimeInterval: next.duration, repeats: false) { [weak self] _ in
				Task { @MainActor in
					self?.dismissToast(next)
				}
			}
		} else {
			nextToastTimer = nil
			#if os(macOS)
				OverlayWindow.toast.close()
			#elseif os(iOS) || os(visionOS)
				hideHostWindowWhenIdle()
			#endif
		}
	}
	
	func dismissToast(_ toast: Toast?) {
		if toast?.isEqual(to: currentToast) == true { clearDismissTimer() }
		if let toast, let index = toasts.firstIndex(where: { $0.isEqual(to: toast) }) {
			toasts.remove(at: index)
		}
		
		withAnimation(.easeIn(duration: Achtung.hideToastDuration)) {
			currentToast = nil
		}
		
		nextToastTimer = Timer.scheduledTimer(withTimeInterval: Achtung.hideToastDuration, repeats: false) { [weak self] _ in
			Task { @MainActor in self?.showNextToast() }
		}
	}
	
	func dismissCurrentToast() {
		if let currentToast { dismissToast(currentToast) }
	}
	
}

//@available(OSX 10.15, iOS 13.0, *)
//public extension AchtungAlertableView {
//	func achtung<Item: Identifiable>(item target: Binding<Item?>, content: (Item) -> Achtung.Alert?) -> some View {
//		if let item = target.wrappedValue, let alert = content(item) {
//			achtung(title: alert.title, message: alert.message, tag: alert.tag, buttons: alert.buttons)
//			DispatchQueue.main.async { target.wrappedValue = nil }
//		}
//		return self
//	}
//}

#endif

