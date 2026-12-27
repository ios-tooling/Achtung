//
//  Achtung.Toast.swift
//  
//
//  Created by Ben Gottlieb on 12/7/21.
//

import SwiftUI

public enum ToastNativity: String, Sendable { case custom, ifPossible, native }

public extension Achtung {
	static nonisolated let onScreenTime: TimeInterval = 5
	static nonisolated let longOnScreenTime: TimeInterval = 10
	static nonisolated let showToastDuration: TimeInterval = 0.5
	static nonisolated let hideToastDuration: TimeInterval = 0.4
	static nonisolated let showAlertDuration: TimeInterval = 0.2
	static nonisolated let hideAlertDuration: TimeInterval = 0.2

	struct Toast: @unchecked Sendable {
		public let id: String
		public var title: String?
		public var localizedTitle: String?
		public var message: String?
		public var nativity: ToastNativity
		public var error: Error?
		var isErrorRecorded = false	// already in recordedErrors, so showing the toast leaves it out
		public let leading: AnyView?
		
		public var duration: TimeInterval
		
		public var foregroundColor: Color?
		public var borderColor: Color?
		public var backgroundColor: Color?
		public var sharingTitle: String?
		public var borderWidth: CGFloat = 2
		public var cornerRadius: CGFloat = 8
		public var titleFont = Font.system(size: 18, weight: .semibold)
		public var messageFont = Font.system(size: 16, weight: .regular)
		public var tapAction: (@MainActor () async -> Void)?
		public var accessoryView: AnyView?
		public var file: StaticString
		public var function: StaticString
		public var line: UInt
		
		@MainActor public init<Leading: View>(id: String = UUID().uuidString, _ title: String? = nil, _ nativity: ToastNativity = .ifPossible, localized: String? = nil, message: String? = nil, error: Error? = nil, duration: TimeInterval? = nil, foreground: Color? = nil, border: Color? = nil, background: Color? = nil, sharingTitle: String? = nil, file: StaticString = #file, function: StaticString = #function, line: UInt = #line, @ViewBuilder leadingView: @escaping () -> Leading, tapAction: (@MainActor () async -> Void)? = nil) {
			self.init(id: id, title, nativity, localized: localized, message: message, error: error, duration: duration, foreground: foreground, border: border, background: background, sharingTitle: sharingTitle, file: file, function: function, line: line, leading: { AnyView(leadingView()) }, accessory: { EmptyView() }, tapAction: tapAction)
		}

		@MainActor public init<Accessory: View>(id: String = UUID().uuidString, _ title: String? = nil,_ nativity: ToastNativity = .ifPossible, localized: String? = nil, message: String? = nil, error: Error? = nil, duration: TimeInterval? = nil, foreground: Color? = nil, border: Color? = nil, background: Color? = nil, sharingTitle: String? = nil, file: StaticString = #file, function: StaticString = #function, line: UInt = #line, @ViewBuilder accessory: @escaping  () -> Accessory, tapAction: (@MainActor () async -> Void)? = nil) {
			self.init(id: id, title, nativity, localized: localized, message: message, error: error, duration: duration, foreground: foreground, border: border, background: background, sharingTitle: sharingTitle, file: file, function: function, line: line, leading: { EmptyView() }, accessory: { AnyView(accessory()) }, tapAction: tapAction)
		}

		@MainActor public init<Leading: View, Accessory: View>(id: String = UUID().uuidString, _ title: String? = nil, _ nativity: ToastNativity = .ifPossible, localized: String? = nil, message: String? = nil, error: Error? = nil, duration: TimeInterval? = nil, foreground: Color? = nil, border: Color? = nil, background: Color? = nil, sharingTitle: String? = nil, file: StaticString = #file, function: StaticString = #function, line: UInt = #line, @ViewBuilder leading: @escaping () -> Leading, @ViewBuilder accessory: @escaping () -> Accessory, tapAction: (@MainActor () async -> Void)? = nil) {
			self.init(id: id, title, nativity, localized: localized, message: message, error: error, duration: duration, foreground: foreground, border: border, background: background, sharingTitle: sharingTitle, file: file, function: function, line: line, leadingView: AnyView(leading()), accessoryView: AnyView(accessory()), tapAction: tapAction)
		}
		
		func isEqual(to toast: Toast?) -> Bool {
			toast?.line == line && String(describing: toast?.file ?? "") == String(describing: file) && String(describing: toast?.function ?? "") == String(describing: function)
		}

		public init(id: String = UUID().uuidString, _ title: String? = nil, _ nativity: ToastNativity = .ifPossible, localized: String? = nil, message: String? = nil, error: Error? = nil, duration: TimeInterval? = nil, foreground: Color? = nil, border: Color? = nil, background: Color? = nil, sharingTitle: String? = nil, file: StaticString = #file, function: StaticString = #function, line: UInt = #line, tapAction: (@MainActor () async -> Void)? = nil) {
			self.id = id
			self.title = title
			self.localizedTitle = localized
			self.duration = duration ?? ((message == nil || title == nil) ? Achtung.onScreenTime : Achtung.longOnScreenTime)
			self.message = error?.achtungDescription ?? message
			self.error = error
			self.nativity = nativity
			self.tapAction = tapAction
			self.foregroundColor = foreground
			self.borderColor = border
			self.backgroundColor = background
			self.sharingTitle = sharingTitle
			self.nativity = nativity == .ifPossible ? .native : nativity
			self.leading = nil
			self.accessoryView = nil
			self.file = file
			self.function = function
			self.line = line
		}

		@MainActor public init(id: String = UUID().uuidString, _ title: String? = nil, _ nativity: ToastNativity = .ifPossible, localized: String? = nil, message: String? = nil, error: Error? = nil, duration: TimeInterval? = nil, foreground: Color? = nil, border: Color? = nil, background: Color? = nil, sharingTitle: String? = nil, file: StaticString = #file, function: StaticString = #function, line: UInt = #line, leadingView: AnyView?, accessoryView: AnyView?, tapAction: (@MainActor () async -> Void)? = nil) {
			
			self.id = id
			self.title = title
			self.localizedTitle = localized
			self.duration = duration ?? ((message == nil || title == nil) ? Achtung.onScreenTime : Achtung.longOnScreenTime)
			self.message = error?.achtungDescription ?? message
			self.error = error
			self.nativity = nativity
			self.tapAction = tapAction
			self.foregroundColor = foreground
			self.borderColor = border
			self.backgroundColor = background
			self.sharingTitle = sharingTitle
			self.nativity = nativity == .ifPossible ? .native : nativity
			self.leading = leadingView
			self.accessoryView = accessoryView
			self.file = file
			self.function = function
			self.line = line
		}

		@available(macOS 13, iOS 16, watchOS 9, *)
		public init(id: String = UUID().uuidString, _ title: String? = nil, _ nativity: ToastNativity = .ifPossible, localized: LocalizedStringResource, message: String? = nil, error: Error? = nil, duration: TimeInterval? = nil, foreground: Color? = nil, border: Color? = nil, background: Color? = nil, sharingTitle: String? = nil, file: StaticString = #file, function: StaticString = #function, line: UInt = #line, tapAction: (@MainActor () async -> Void)? = nil) {
			self.init(id: id, title, nativity, localized: String(localized: localized), message: message, error: error, duration: duration, foreground: foreground, border: border, background: background, sharingTitle: sharingTitle, file: file, function: function, line: line, tapAction: tapAction)
		}

		@available(macOS 13, iOS 16, watchOS 9, *)
		@MainActor public init<Leading: View>(id: String = UUID().uuidString, _ title: String? = nil, _ nativity: ToastNativity = .ifPossible, localized: LocalizedStringResource, message: String? = nil, error: Error? = nil, duration: TimeInterval? = nil, foreground: Color? = nil, border: Color? = nil, background: Color? = nil, sharingTitle: String? = nil, file: StaticString = #file, function: StaticString = #function, line: UInt = #line, @ViewBuilder leadingView: @escaping () -> Leading, tapAction: (@MainActor () async -> Void)? = nil) {
			self.init(id: id, title, nativity, localized: String(localized: localized), message: message, error: error, duration: duration, foreground: foreground, border: border, background: background, sharingTitle: sharingTitle, file: file, function: function, line: line, leadingView: leadingView, tapAction: tapAction)
		}

		@available(macOS 13, iOS 16, watchOS 9, *)
		@MainActor public init<Accessory: View>(id: String = UUID().uuidString, _ title: String? = nil, _ nativity: ToastNativity = .ifPossible, localized: LocalizedStringResource, message: String? = nil, error: Error? = nil, duration: TimeInterval? = nil, foreground: Color? = nil, border: Color? = nil, background: Color? = nil, sharingTitle: String? = nil, file: StaticString = #file, function: StaticString = #function, line: UInt = #line, @ViewBuilder accessory: @escaping () -> Accessory, tapAction: (@MainActor () async -> Void)? = nil) {
			self.init(id: id, title, nativity, localized: String(localized: localized), message: message, error: error, duration: duration, foreground: foreground, border: border, background: background, sharingTitle: sharingTitle, file: file, function: function, line: line, accessory: accessory, tapAction: tapAction)
		}

		@available(macOS 13, iOS 16, watchOS 9, *)
		@MainActor public init<Leading: View, Accessory: View>(id: String = UUID().uuidString, _ title: String? = nil, _ nativity: ToastNativity = .ifPossible, localized: LocalizedStringResource, message: String? = nil, error: Error? = nil, duration: TimeInterval? = nil, foreground: Color? = nil, border: Color? = nil, background: Color? = nil, sharingTitle: String? = nil, file: StaticString = #file, function: StaticString = #function, line: UInt = #line, @ViewBuilder leading: @escaping () -> Leading, @ViewBuilder accessory: @escaping () -> Accessory, tapAction: (@MainActor () async -> Void)? = nil) {
			self.init(id: id, title, nativity, localized: String(localized: localized), message: message, error: error, duration: duration, foreground: foreground, border: border, background: background, sharingTitle: sharingTitle, file: file, function: function, line: line, leading: leading, accessory: accessory, tapAction: tapAction)
		}

		@MainActor static let sample = Achtung.Toast("Look at me!")
		
		@MainActor func share() {
			#if os(iOS) || os(visionOS)
				UIApplication.share(something: [(title ?? "") + "\n" + (message ?? "")])
			#endif
		}
		
		func equal(to toast: Toast) -> Bool {
			toast.line == line && String(describing: toast.function) == String(describing: function) && String(describing: toast.file) == String(describing: file)
		}
	}
	
}

extension Error {
	var achtungDescription: String {
		if let decode = self.decodingDescription { return decode }
		let localized = localizedDescription
		if !localized.contains("error 0.)") { return localized }
		
		let debug = (self as CustomDebugStringConvertible).debugDescription
		return debug.components(separatedBy: ".").joined(separator: ", ")
	}
}
