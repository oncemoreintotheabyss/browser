import SwiftUI

/// The text field that shows the page's URL and accepts a new one.
struct AddressBar: View {
  @Bindable var viewModel: BrowserTabViewModel
  @FocusState private var isFocused: Bool

  var body: some View {
    TextField("Search or enter a web address", text: $viewModel.addressText)
      .textFieldStyle(.roundedBorder)
      .autocorrectionDisabled()
      .focused($isFocused)
      .frame(minWidth: 200, idealWidth: 480, maxWidth: 720)
      .onSubmit(submit)
      .onChange(of: isFocused) {
        if !isFocused {
          viewModel.discardTypedAddress()
        }
      }
  }

  private func submit() {
    viewModel.submitAddress()
  }
}
