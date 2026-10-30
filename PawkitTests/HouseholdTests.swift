import Foundation
import Testing
@testable import Pawkit

struct HouseholdTests {
    @Test func adoptionInterestsSurviveStorage() throws {
        var interests = AdoptionInterests()
        #expect(interests.isEmpty)
        interests.animals = [.dog, .rabbit]
        interests.sizes = [.small]
        let restored = try #require(AdoptionInterests(rawValue: interests.rawValue))
        #expect(restored == interests)
        #expect(restored.titles.count == 3)
        // Lo guardado antes con edades se sigue leyendo.
        let legacy = try #require(AdoptionInterests(rawValue: #"{"animals":["cat"],"sizes":[],"ages":["young"]}"#))
        #expect(legacy.animals == [.cat])
    }

    @Test func coOwnersSaveUpdateAndRemove() throws {
        var list = CoOwnerList()
        var ana = CoOwner(name: "Ana Gómez", relation: .partner, email: "ana@example.com")
        list.save(ana)
        list.save(CoOwner(name: "Leo", relation: .child))
        ana.relation = .friend
        list.save(ana)
        #expect(list.items.count == 2)
        #expect(list.items.first?.relation == .friend)
        #expect(ana.initials == "AG")

        let restored = try #require(CoOwnerList(rawValue: list.rawValue))
        #expect(restored == list)
        #expect(restored.items.first?.color == ana.color)

        list.remove(ana)
        #expect(list.items.map(\.name) == ["Leo"])
    }

    @Test func invalidStorageFallsBack() {
        #expect(AdoptionInterests(rawValue: "nope") == nil)
        #expect(CoOwnerList(rawValue: "{") == nil)
    }
}

struct UserDirectoryTests {
    @Test func findsRegisteredUsersByPhoneOrEmail() {
        #expect(UserDirectory.match("809-555-0101")?.id == "u-ana")
        #expect(UserDirectory.match("+1 (809) 555 0101")?.id == "u-ana")
        #expect(UserDirectory.match("CARLOS@example.com")?.id == "u-carlos")
        #expect(UserDirectory.match("809 555 9999") == nil)
        #expect(UserDirectory.match("555") == nil)
        #expect(UserDirectory.match("  ") == nil)
    }

    @Test func oldCoOwnersWithoutAccountStillLoad() throws {
        let stored = #"[{"id":"0A000000-0000-0000-0000-000000000001","name":"Leo","relation":"child","email":"","phone":""}]"#
        let list = try #require(CoOwnerList(rawValue: stored))
        #expect(list.items.first?.accountID == nil)
    }
}

struct CoOwnerInviteTests {
    @Test func pendingInvitesCanBeAccepted() {
        var list = CoOwnerList()
        list.save(CoOwner(name: "Ana", relation: .partner, accountID: "u-ana", invite: .pending))
        list.save(CoOwner(name: "Leo", relation: .child))
        list.save(CoOwner(name: "Sofía", relation: .friend, accountID: "u-sofia"))
        #expect(list.items.last?.inviteStatus == .pending)
        list.acceptPendingInvites()
        #expect(list.items.map(\.inviteStatus) == [.accepted, nil, .accepted])
    }
}

struct InviteServerTests {
    @Test func invitationTravelsBetweenAccounts() throws {
        var server = InviteServer()
        let coOwner = UUID()
        server.send(Invitation(coOwnerID: coOwner, fromID: MockAccounts.jupegro.id, fromName: "Jupegro",
                               toID: MockAccounts.tester.id, relation: .child))
        #expect(server.status(forCoOwner: coOwner) == .pending)
        let incoming = try #require(server.pending(for: MockAccounts.tester.id).first)
        #expect(server.pending(for: MockAccounts.jupegro.id).isEmpty)

        server.respond(to: incoming.id, with: .accepted)
        #expect(server.status(forCoOwner: coOwner) == .accepted)
        #expect(server.pending(for: MockAccounts.tester.id).isEmpty)

        let restored = try #require(InviteServer(rawValue: server.rawValue))
        #expect(restored == server)
    }

    @Test func relationIsSeenFromTheOtherSide() {
        #expect(CoOwner.Relation.child.inverse == .parent)
        #expect(CoOwner.Relation.parent.inverse == .child)
        #expect(CoOwner.Relation.roommate.inverse == .roommate)
    }

    @Test func searchSkipsYourOwnAccount() async {
        #expect(await UserDirectory.find("prueba@example.com", excluding: MockAccounts.jupegro.id) == MockAccounts.tester)
        #expect(await UserDirectory.find("jupegro@example.com", excluding: MockAccounts.jupegro.id) == nil)
        #expect(MockAccounts.account(for: .apple) == MockAccounts.jupegro)
        #expect(MockAccounts.account(for: .google) == MockAccounts.tester)
    }
}
