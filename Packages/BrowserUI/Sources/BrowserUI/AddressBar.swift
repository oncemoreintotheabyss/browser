import SwiftUI

/// The text field that shows the page's URL and accepts a new one, or text
/// to search for. While suggestions show, the up and down arrows move
/// through them and Escape hides them.
struct AddressBar: View {
  @Bindable var viewModel: BrowserTabViewModel
  @FocusState private var isFocused: Bool
  @State private var selection: TextSelection?

  /// The narrowest the text field gets.
  static let minimumFieldWidth: CGFloat = 120

  /// The room on each side of the text inside the focus ring, on macOS.
  static let focusRingPadding: CGFloat = 8

  /// The narrowest the address bar gets on macOS: the field and the room
  /// around it.
  static let minimumWidth = minimumFieldWidth + 2 * focusRingPadding

  var body: some View {
    TextField("Search or enter a web address", text: $viewModel.addressText, selection: $selection)
      .addressInputTraits()
      .focused($isFocused)
      #if os(macOS)
        // Plain inside the address capsule, whose glass is its background.
        // As wide as in the sketch it came from, narrower in a narrow window.
        .textFieldStyle(.plain)
        .frame(minWidth: Self.minimumFieldWidth, maxWidth: 315)
        // Room inside the focus ring, so the text does not touch it.
        .padding(.horizontal, Self.focusRingPadding)
        // The loading fill, with the focus ring drawn over its edge.
        .background {
          ZStack {
            loadingFill
            AddressFocusRing(isFocused: isFocused)
          }
          .clipShape(.capsule)
          // Taller than the text, still inside the address capsule.
          .padding(.vertical, -4)
        }
      #else
        .textFieldStyle(.roundedBorder)
        .frame(minWidth: Self.minimumFieldWidth, maxWidth: .infinity)
        // The rounded border draws an opaque background, so the loading
        // fill tints the field from over it.
        .overlay { loadingFill.clipShape(.rect(cornerRadius: 6)) }
      #endif
      .onSubmit(submit)
      .dropDestination(for: URL.self) { urls, _ in
        guard let url = urls.first, url.isFileURL else { return false }
        viewModel.openFile(url)
        return true
      }
      .onKeyPress(.downArrow) {
        viewModel.moveSuggestionHighlightDown() ? .handled : .ignored
      }
      .onKeyPress(.upArrow) {
        viewModel.moveSuggestionHighlightUp() ? .handled : .ignored
      }
      .onKeyPress(.escape) {
        viewModel.dismissSuggestions() ? .handled : .ignored
      }
      .onChange(of: isFocused) {
        if !isFocused {
          viewModel.discardTypedAddress()
        }
      }
      .onChange(of: viewModel.addressText, dropSelectionUnlessTyping)
      .onChange(
        of: viewModel.isAddressBarFocusRequested, initial: true, focusAndSelectAllIfRequested
      )
      .onChange(of: viewModel.isAddressBarLeaveRequested, leaveIfRequested)
  }

  private var loadingFill: some View {
    AddressLoadingFill(progress: viewModel.progress, isLoading: viewModel.isLoading)
  }

  /// Gives up the focus, leaving nothing selected, once an address is
  /// submitted.
  private func leaveIfRequested() {
    guard viewModel.isAddressBarLeaveRequested else { return }

    selection = nil
    isFocused = false
    viewModel.addressBarLeft()
  }

  /// A selection made in one address is meaningless in the next: kept, it
  /// shows part of the newly loaded URL as selected. Only typing keeps it.
  private func dropSelectionUnlessTyping() {
    guard viewModel.typedAddress == nil else { return }

    selection = nil
  }

  private func submit() {
    viewModel.submitAddress()
  }

  private func focusAndSelectAllIfRequested() {
    guard viewModel.isAddressBarFocusRequested else { return }

    let text = viewModel.addressText
    isFocused = true
    selection = TextSelection(range: text.startIndex..<text.endIndex)
    viewModel.addressBarTookFocus()
  }
}
