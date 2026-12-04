/// A member as declared, once, with the definition it was declared in.
struct DeclaredMember {
  enum Owner: Equatable {
    case callbackInterface
    case interface
    case interfaceMixin
    case namespace
  }

  var member: IDLMember
  var owner: Owner
  var ownerName: String
}

extension IDLModel {
  /// Every member as declared, once each: an interface's own and its partials' members, each
  /// mixin's members (not again for each interface that includes it), each namespace's and each
  /// callback interface's, in a stable order.
  func declaredMembers() -> [DeclaredMember] {
    var members: [DeclaredMember] = []
    for interface in interfaces.values.sorted(by: { $0.name < $1.name }) {
      for merged in interface.members
      where merged.origin.kind == .interface || merged.origin.kind == .partialInterface {
        members.append(
          DeclaredMember(member: merged.member, owner: .interface, ownerName: interface.name))
      }
    }
    for mixin in interfaceMixins.values.sorted(by: { $0.name < $1.name }) {
      for merged in mixin.members {
        members.append(
          DeclaredMember(member: merged.member, owner: .interfaceMixin, ownerName: mixin.name))
      }
    }
    for namespace in namespaces.values.sorted(by: { $0.name < $1.name }) {
      for merged in namespace.members {
        members.append(
          DeclaredMember(member: merged.member, owner: .namespace, ownerName: namespace.name))
      }
    }
    for interface in callbackInterfaces.values.sorted(by: { $0.name < $1.name }) {
      for member in interface.members {
        members.append(
          DeclaredMember(member: member, owner: .callbackInterface, ownerName: interface.name))
      }
    }
    return members
  }

  /// The interfaces in name order.
  var sortedInterfaces: [IDLMergedInterface] { interfaces.values.sorted { $0.name < $1.name } }

  /// The dictionaries in name order.
  var sortedDictionaries: [IDLDictionary] { dictionaries.values.sorted { $0.name < $1.name } }

  /// `interface` and the interfaces it inherits from, nearest first, stopping before a cycle or
  /// an unknown name. https://webidl.spec.whatwg.org/#dfn-inherited-interfaces
  func inheritanceChain(of interface: IDLMergedInterface) -> [IDLMergedInterface] {
    var chain = [interface]
    var seen: Set<String> = [interface.name]
    while let parentName = chain[chain.count - 1].inheritance,
      let parent = interfaces[parentName], seen.insert(parentName).inserted
    {
      chain.append(parent)
    }
    return chain
  }

  /// `dictionary` and the dictionaries it inherits from, nearest first, stopping before a cycle
  /// or an unknown name. https://webidl.spec.whatwg.org/#dfn-inherited-dictionaries
  func inheritanceChain(of dictionary: IDLDictionary) -> [IDLDictionary] {
    var chain = [dictionary]
    var seen: Set<String> = [dictionary.name]
    while let parentName = chain[chain.count - 1].inheritance,
      let parent = dictionaries[parentName], seen.insert(parentName).inserted
    {
      chain.append(parent)
    }
    return chain
  }
}
