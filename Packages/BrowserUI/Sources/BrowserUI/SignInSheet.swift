import SwiftUI

/// Asks for the user name and password a proxy wants, with a choice to save
/// them in the Keychain. Cancel leaves the proxy's refusal as the page.
struct SignInSheet: View {
  let request: SignInRequest
  let onAnswer: (SignInAnswer?) -> Void

  @State private var userName: String
  @State private var password = ""
  @State private var save = false

  init(request: SignInRequest, onAnswer: @escaping (SignInAnswer?) -> Void) {
    self.request = request
    self.onAnswer = onAnswer
    _userName = State(initialValue: request.userName)
  }

  var body: some View {
    NavigationStack {
      Form {
        Section {
          TextField("User Name", text: $userName)
            .textContentType(.username)
            .autocorrectionDisabled()
          SecureField("Password", text: $password)
            .textContentType(.password)
          Toggle("Save in Keychain", isOn: $save)
        } header: {
          Text(message)
        }
      }
      .formStyle(.grouped)
      .navigationTitle("Proxy Sign In")
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button("Cancel") { onAnswer(nil) }
        }
        ToolbarItem(placement: .confirmationAction) {
          Button("Sign In") {
            onAnswer(SignInAnswer(userName: userName, password: password, save: save))
          }
          .disabled(userName.isEmpty)
        }
      }
    }
    .interactiveDismissDisabled()
    .frame(minWidth: 360, minHeight: 260)
  }

  /// Which proxy asks, in which realm, and whether it refused the last try.
  private var message: String {
    var text = "The proxy \(request.host):\(request.port) asks for a user name and password"
    if let realm = request.realm, !realm.isEmpty { text += " for “\(realm)”" }
    text += "."
    if request.isRetry { text += " It did not accept the last ones." }
    return text
  }
}
