import { CallableRequest } from "firebase-functions/v2/https";
import { deleteDocumentLogic } from "../delete-document";
import { getAdminFirestore } from "../../../core/firebase/admin-app";
import { AppError } from "../../../shared/errors/app-error";

jest.mock("../../../core/firebase/admin-app.js", () => ({
  getAdminFirestore: jest.fn(),
}));

const makeRequest = (data: object, uid = "uid-1") =>
  ({ auth: { uid, token: {} }, data }) as unknown as CallableRequest;

describe("deleteDocumentLogic", () => {
  let mockTx: { get: jest.Mock; update: jest.Mock };
  let mockDocRef: object;
  let mockChildrenQuery: { where: jest.Mock; limit: jest.Mock };

  beforeEach(() => {
    jest.clearAllMocks();
    mockDocRef = {};
    mockTx = { get: jest.fn(), update: jest.fn() };
    const mockRunTransaction = jest.fn().mockImplementation(async (cb: Function) => cb(mockTx));
    const mockDoc = jest.fn().mockReturnValue(mockDocRef);
    mockChildrenQuery = {
      where: jest.fn().mockReturnThis(),
      limit: jest.fn().mockReturnThis(),
    };
    const mockCollection = jest.fn().mockImplementation((name: string) => {
      if (name === "documents") {
        return {
          doc: mockDoc,
          where: jest.fn().mockReturnValue(mockChildrenQuery),
        };
      }
      if (name === "users") {
        return { doc: jest.fn().mockReturnValue({}) };
      }
      return {};
    });
    (getAdminFirestore as jest.Mock).mockReturnValue({
      collection: mockCollection,
      runTransaction: mockRunTransaction,
    });
  });

  it("soft-deletes document when caller is the owner", async () => {
    mockTx.get
      .mockResolvedValueOnce({ exists: true, data: () => ({ ownerId: "uid-1", isDeleted: false, isLocked: false }) })
      .mockResolvedValueOnce({ data: () => ({ role: "editor" }) });

    const result = await deleteDocumentLogic(makeRequest({ documentId: "doc-1" }));

    expect(result).toEqual({ success: true });
    expect(mockTx.update).toHaveBeenCalledWith(mockDocRef, expect.objectContaining({ isDeleted: true }));
  });

  it("soft-deletes document when caller is admin", async () => {
    mockTx.get
      .mockResolvedValueOnce({ exists: true, data: () => ({ ownerId: "other-uid", isDeleted: false, isLocked: false }) })
      .mockResolvedValueOnce({ data: () => ({ role: "admin" }) });

    const result = await deleteDocumentLogic(makeRequest({ documentId: "doc-1" }));

    expect(result).toEqual({ success: true });
  });

  it("throws invalid-argument when documentId is missing", async () => {
    await expect(deleteDocumentLogic(makeRequest({}))).rejects.toThrow(AppError);
  });

  it("throws not-found when document does not exist", async () => {
    mockTx.get.mockResolvedValueOnce({ exists: false });

    await expect(deleteDocumentLogic(makeRequest({ documentId: "doc-1" }))).rejects.toThrow("Documento no encontrado");
  });

  it("throws permission-denied when caller is not owner or admin", async () => {
    mockTx.get
      .mockResolvedValueOnce({ exists: true, data: () => ({ ownerId: "other-uid", isDeleted: false }) })
      .mockResolvedValueOnce({ data: () => ({ role: "lector" }) });

    await expect(deleteDocumentLogic(makeRequest({ documentId: "doc-1" }))).rejects.toThrow(
      "No tenés permisos para eliminar este documento"
    );
  });

  it("returns success without updating when document is already deleted", async () => {
    mockTx.get
      .mockResolvedValueOnce({ exists: true, data: () => ({ ownerId: "uid-1", isDeleted: true }) })
      .mockResolvedValueOnce({ data: () => ({ role: "editor" }) });

    const result = await deleteDocumentLogic(makeRequest({ documentId: "doc-1" }));

    expect(result).toEqual({ success: true });
    expect(mockTx.update).not.toHaveBeenCalled();
  });

  it("blocks deleting a folder that still has content", async () => {
    mockTx.get
      .mockResolvedValueOnce({
        exists: true,
        data: () => ({ ownerId: "uid-1", isDeleted: false, isLocked: false, isFolder: true, folderScope: "personal" }),
      })
      .mockResolvedValueOnce({ data: () => ({ role: "editor" }) })
      .mockResolvedValueOnce({ empty: false });

    await expect(deleteDocumentLogic(makeRequest({ documentId: "folder-1" }))).rejects.toThrow(
      "La carpeta tiene contenido y no se puede eliminar",
    );
    expect(mockTx.update).not.toHaveBeenCalled();
  });

  it("allows deleting an empty personal folder when caller is the owner", async () => {
    mockTx.get
      .mockResolvedValueOnce({
        exists: true,
        data: () => ({ ownerId: "uid-1", isDeleted: false, isLocked: false, isFolder: true, folderScope: "personal" }),
      })
      .mockResolvedValueOnce({ data: () => ({ role: "editor" }) })
      .mockResolvedValueOnce({ empty: true });

    const result = await deleteDocumentLogic(makeRequest({ documentId: "folder-1" }));

    expect(result).toEqual({ success: true });
    expect(mockTx.update).toHaveBeenCalledWith(
      mockDocRef,
      expect.objectContaining({ isDeleted: true }),
    );
  });

  it("throws permission-denied when non-admin tries to delete a shared folder", async () => {
    mockTx.get
      .mockResolvedValueOnce({
        exists: true,
        data: () => ({ ownerId: "admin-uid", isDeleted: false, isLocked: false, isFolder: true, folderScope: "shared" }),
      })
      .mockResolvedValueOnce({ data: () => ({ role: "lector" }) });

    await expect(deleteDocumentLogic(makeRequest({ documentId: "folder-1" }))).rejects.toThrow(
      "No tenés permisos para eliminar esta carpeta",
    );
  });
});
