import { CallableRequest } from "firebase-functions/v2/https";
import { restoreDocumentVersionLogic } from "../restore-document-version";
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

describe("restoreDocumentVersionLogic", () => {
  let mockTx: { get: jest.Mock; set: jest.Mock; update: jest.Mock };
  let mockNewVersionRef: { id: string };

  beforeEach(() => {
    jest.clearAllMocks();
    mockNewVersionRef = { id: "new-ver-id" };
    mockTx = { get: jest.fn(), set: jest.fn(), update: jest.fn() };
    const mockRunTransaction = jest.fn().mockImplementation(async (cb: Function) => cb(mockTx));

    const mockVersionsCollection = {
      doc: jest.fn().mockImplementation((id?: string) => (id ? {} : mockNewVersionRef)),
    };
    const mockDocRef = { collection: jest.fn().mockReturnValue(mockVersionsCollection) };
    const mockDocumentsCollection = { doc: jest.fn().mockReturnValue(mockDocRef) };

    (getAdminFirestore as jest.Mock).mockReturnValue({
      collection: jest.fn().mockReturnValue(mockDocumentsCollection),
      runTransaction: mockRunTransaction,
    });
  });

  it("restores a version and creates a new version entry", async () => {
    mockTx.get
      .mockResolvedValueOnce({
        exists: true,
        data: () => ({
          isDeleted: false,
          isLocked: false,
          versionNumber: 3,
          publishedVersionId: "ver-1",
          ownerId: "uid-1",
        }),
      })
      .mockResolvedValueOnce({ data: () => ({ role: "editor" }) })
      .mockResolvedValueOnce({ exists: true, data: () => ({ markdownContent: "# Restored content" }) });

    const result = await restoreDocumentVersionLogic(
      makeRequest({ documentId: "doc-1", versionId: "ver-1" }),
    );

    expect(result).toEqual({ success: true });
    expect(mockTx.set).toHaveBeenCalledWith(
      mockNewVersionRef,
      expect.objectContaining({
        versionNumber: 4,
        markdownContent: "# Restored content",
        author: "Ana García",
        baseVersionId: "ver-1",
      }),
    );
    expect(mockTx.update).toHaveBeenCalledWith(
      expect.anything(),
      expect.objectContaining({ versionNumber: 4 }),
    );
  });

  it("throws invalid-argument when params are missing", async () => {
    await expect(restoreDocumentVersionLogic(makeRequest({ documentId: "doc-1" }))).rejects.toThrow(AppError);
  });

  it("throws not-found when document does not exist", async () => {
    mockTx.get.mockResolvedValueOnce({ exists: false });

    await expect(
      restoreDocumentVersionLogic(makeRequest({ documentId: "doc-1", versionId: "ver-1" })),
    ).rejects.toThrow("Documento no encontrado");
  });

  it("throws failed-precondition when document is deleted", async () => {
    mockTx.get
      .mockResolvedValueOnce({
        exists: true,
        data: () => ({ isDeleted: true, ownerId: "uid-1" }),
      })
      .mockResolvedValueOnce({ data: () => ({ role: "editor" }) });

    await expect(
      restoreDocumentVersionLogic(makeRequest({ documentId: "doc-1", versionId: "ver-1" })),
    ).rejects.toThrow("Documento eliminado");
  });

  it("throws failed-precondition when document is locked by another user", async () => {
    mockTx.get.mockResolvedValueOnce({
      exists: true,
      data: () => ({
        isDeleted: false,
        isLocked: true,
        lockedByUserId: "other-uid",
        lockedAt: null,
        ownerId: "uid-1",
      }),
    });

    await expect(
      restoreDocumentVersionLogic(makeRequest({ documentId: "doc-1", versionId: "ver-1" })),
    ).rejects.toThrow("Documento bloqueado por otro usuario");
  });

  it("throws not-found when version does not exist", async () => {
    mockTx.get
      .mockResolvedValueOnce({
        exists: true,
        data: () => ({ isDeleted: false, isLocked: false, ownerId: "uid-1" }),
      })
      .mockResolvedValueOnce({ data: () => ({ role: "editor" }) })
      .mockResolvedValueOnce({ exists: false });

    await expect(
      restoreDocumentVersionLogic(makeRequest({ documentId: "doc-1", versionId: "ver-1" })),
    ).rejects.toThrow("Versión no encontrada");
  });

  it("throws failed-precondition when version has empty content", async () => {
    mockTx.get
      .mockResolvedValueOnce({
        exists: true,
        data: () => ({ isDeleted: false, isLocked: false, ownerId: "uid-1" }),
      })
      .mockResolvedValueOnce({ data: () => ({ role: "editor" }) })
      .mockResolvedValueOnce({ exists: true, data: () => ({ markdownContent: "   " }) });

    await expect(
      restoreDocumentVersionLogic(makeRequest({ documentId: "doc-1", versionId: "ver-1" })),
    ).rejects.toThrow("La versión no tiene contenido");
  });
});
