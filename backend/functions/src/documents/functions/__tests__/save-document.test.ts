import { CallableRequest } from "firebase-functions/v2/https";
import { saveDocumentLogic } from "../save-document";
import { getAdminFirestore } from "../../../core/firebase/admin-app";
import { AppError } from "../../../shared/errors/app-error";

jest.mock("../../../core/firebase/admin-app.js", () => ({
  getAdminFirestore: jest.fn(),
}));

jest.mock("../../../shared/users/get-user-full-name.js", () => ({
  getUserFullName: jest.fn().mockResolvedValue("Ana García"),
}));

const makeRequest = (data: object, uid = "uid-1") =>
  ({ auth: { uid, token: {} }, data }) as unknown as CallableRequest;

const baseDoc = { ownerId: "uid-1", isLocked: false, versionNumber: 2, versionLabel: "v2.0" };

describe("saveDocumentLogic", () => {
  let mockTx: { get: jest.Mock; set: jest.Mock; update: jest.Mock };
  let mockVersionRef: { id: string };
  let mockDocRef: { collection: jest.Mock };

  beforeEach(() => {
    jest.clearAllMocks();
    mockVersionRef = { id: "ver-new" };
    mockTx = { get: jest.fn(), set: jest.fn(), update: jest.fn() };
    const mockRunTransaction = jest.fn().mockImplementation(async (cb: Function) => cb(mockTx));

    const mockVersionsCollection = { doc: jest.fn().mockReturnValue(mockVersionRef) };
    mockDocRef = { collection: jest.fn().mockReturnValue(mockVersionsCollection) };

    const mockDocumentsCollection = { doc: jest.fn().mockReturnValue(mockDocRef) };
    const mockUsersCollection = { doc: jest.fn().mockReturnValue({}) };

    (getAdminFirestore as jest.Mock).mockReturnValue({
      collection: jest.fn().mockImplementation((name: string) => {
        if (name === "documents") return mockDocumentsCollection;
        if (name === "users") return mockUsersCollection;
        return {};
      }),
      runTransaction: mockRunTransaction,
    });
  });

  it("saves document and creates a new version", async () => {
    mockTx.get
      .mockResolvedValueOnce({ data: () => baseDoc })
      .mockResolvedValueOnce({ data: () => ({ role: "editor" }) });

    const result = await saveDocumentLogic(makeRequest({ documentId: "doc-1", markdown: "# New content" }));

    expect(result).toEqual({ success: true });
    expect(mockTx.set).toHaveBeenCalledWith(
      mockVersionRef,
      expect.objectContaining({ versionNumber: 3, markdownContent: "# New content", author: "Ana García" })
    );
    expect(mockTx.update).toHaveBeenCalledWith(
      mockDocRef,
      expect.objectContaining({ versionNumber: 3 })
    );
  });

  it("creates v1.0 on first save for a document initialized at v0.0", async () => {
    mockTx.get
      .mockResolvedValueOnce({
        data: () => ({
          ownerId: "uid-1",
          isLocked: false,
          versionNumber: 0,
          versionLabel: "v0.0",
        }),
      })
      .mockResolvedValueOnce({ data: () => ({ role: "editor" }) });

    await saveDocumentLogic(makeRequest({ documentId: "doc-1", markdown: "# First real content" }));

    expect(mockTx.set).toHaveBeenCalledWith(
      mockVersionRef,
      expect.objectContaining({
        versionNumber: 1,
        versionLabel: "v1.0",
        markdownContent: "# First real content",
      })
    );
    expect(mockTx.update).toHaveBeenCalledWith(
      mockDocRef,
      expect.objectContaining({
        versionNumber: 1,
        versionLabel: "v1.0",
        currentVersionId: "ver-new",
      })
    );
  });

  it("saves document with releaseLock=true and clears lock fields", async () => {
    mockTx.get
      .mockResolvedValueOnce({ data: () => ({ ...baseDoc, isLocked: true, lockedByUserId: "uid-1" }) })
      .mockResolvedValueOnce({ data: () => ({ role: "editor" }) });

    await saveDocumentLogic(makeRequest({ documentId: "doc-1", markdown: "# Content", releaseLock: true }));

    expect(mockTx.update).toHaveBeenCalledWith(
      mockDocRef,
      expect.objectContaining({ isLocked: false, lockedByUserId: null })
    );
  });

  it("allows admin to save a document they do not own", async () => {
    mockTx.get
      .mockResolvedValueOnce({ data: () => ({ ...baseDoc, ownerId: "other-uid" }) })
      .mockResolvedValueOnce({ data: () => ({ role: "admin" }) });

    const result = await saveDocumentLogic(makeRequest({ documentId: "doc-1", markdown: "# Admin edit" }));

    expect(result).toEqual({ success: true });
  });

  it("allows editor to save a document they do not own", async () => {
    mockTx.get
      .mockResolvedValueOnce({ data: () => ({ ...baseDoc, ownerId: "other-uid" }) })
      .mockResolvedValueOnce({ data: () => ({ role: "editor" }) });

    const result = await saveDocumentLogic(makeRequest({ documentId: "doc-1", markdown: "# Editor edit" }));

    expect(result).toEqual({ success: true });
  });

  it("throws not-found when document does not exist", async () => {
    mockTx.get.mockResolvedValueOnce({ data: () => undefined });

    await expect(
      saveDocumentLogic(makeRequest({ documentId: "doc-1", markdown: "# Content" }))
    ).rejects.toThrow("Documento no encontrado");
  });

  it("throws permission-denied when caller is not owner or admin", async () => {
    mockTx.get
      .mockResolvedValueOnce({ data: () => ({ ...baseDoc, ownerId: "other-uid" }) })
      .mockResolvedValueOnce({ data: () => ({ role: "lector" }) });

    await expect(
      saveDocumentLogic(makeRequest({ documentId: "doc-1", markdown: "# Content" }))
    ).rejects.toThrow(AppError);
  });

  it("throws failed-precondition when document is locked by another user", async () => {
    mockTx.get
      .mockResolvedValueOnce({ data: () => ({ ...baseDoc, isLocked: true, lockedByUserId: "other-uid", lockedAt: null }) })
      .mockResolvedValueOnce({ data: () => ({ role: "editor" }) });

    await expect(
      saveDocumentLogic(makeRequest({ documentId: "doc-1", markdown: "# Content" }))
    ).rejects.toThrow("Documento en edición");
  });

  it("includes category and parentId in tx.update when both are provided", async () => {
    mockTx.get
      .mockResolvedValueOnce({ data: () => baseDoc })
      .mockResolvedValueOnce({ data: () => ({ role: "editor" }) });

    await saveDocumentLogic(
      makeRequest({ documentId: "doc-1", markdown: "new content", category: "Engineering", parentId: "folder-1" })
    );

    expect(mockTx.update).toHaveBeenCalledWith(
      mockDocRef,
      expect.objectContaining({
        markdownContent: "new content",
        category: "Engineering",
        parentId: "folder-1",
      })
    );
  });

  it("does NOT include category or parentId in tx.update when they are absent", async () => {
    mockTx.get
      .mockResolvedValueOnce({ data: () => baseDoc })
      .mockResolvedValueOnce({ data: () => ({ role: "editor" }) });

    await saveDocumentLogic(makeRequest({ documentId: "doc-1", markdown: "new content" }));

    const updatePayload = mockTx.update.mock.calls[0][1];
    expect(updatePayload).not.toHaveProperty("category");
    expect(updatePayload).not.toHaveProperty("parentId");
  });
});
