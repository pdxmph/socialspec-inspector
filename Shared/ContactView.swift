import SwiftUI
import UniformTypeIdentifiers
import SocialSpecCore
#if os(iOS)
import Contacts
import ContactsUI
#endif

/// contact.vcf: how to reach this person, and a way to keep the card.
struct ContactView: View {
    let vcard: String
    let siteName: String
    private let card: ContactCard
    #if os(iOS)
    @State private var addingContact = false
    #endif

    init(vcard: String, siteName: String) {
        self.vcard = vcard
        self.siteName = siteName
        card = ContactCard(vcard: vcard)
    }

    var body: some View {
        if card.rows.isEmpty {
            UnreadableFileView()
        } else {
            List {
                ForEach(card.rows) { row in
                    LabeledContent(row.label) {
                        if let link = row.link {
                            Link(row.value, destination: link)
                        } else {
                            Text(row.value).textSelection(.enabled)
                        }
                    }
                }
                Section { keepButton }
            }
        }
    }

    private var fileName: String {
        (card.name ?? siteName).replacing(/[^\w .-]/, with: "") + ".vcf"
    }

    @ViewBuilder private var keepButton: some View {
        #if os(iOS)
        Button("Add to Contacts", systemImage: "person.crop.circle.badge.plus") { addingContact = true }
            .sheet(isPresented: $addingContact) { AddContactSheet(vcard: vcard) }
        #else
        ShareLink(item: VCardFile(text: vcard, name: fileName), preview: SharePreview(fileName)) {
            Label("Save Contact Card", systemImage: "person.crop.square.filled.and.at.rectangle")
        }
        #endif
    }
}

/// A vCard as a file, for sharing or saving.
struct VCardFile: Transferable {
    let text: String
    let name: String

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .vCard) { Data($0.text.utf8) }
            .suggestedFileName { $0.name }
    }
}

#if os(iOS)
/// The system's "unknown contact" card, which offers Create New Contact and Add to Existing.
private struct AddContactSheet: UIViewControllerRepresentable {
    let vcard: String

    func makeUIViewController(context: Context) -> UINavigationController {
        let contact = (try? CNContactVCardSerialization.contacts(with: Data(vcard.utf8)).first) ?? CNContact()
        let controller = CNContactViewController(forUnknownContact: contact)
        controller.contactStore = CNContactStore()
        controller.allowsActions = false
        return UINavigationController(rootViewController: controller)
    }

    func updateUIViewController(_ controller: UINavigationController, context: Context) {}
}
#endif
