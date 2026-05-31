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

  beforeEach(() => {
    jest.clearAllMocks();
    mockDocRef = {};
    mockTx = { get: jest.fn(), update: jest.fn() };
    const mockRunTransaction = jest.fn().mockImplementation(async (cb: Function) => cb(mockTx));
    const mockDoc = jest.fn().mockReturnValue(mockDocRef);
    const mockCollection = jest.fn().mockReturnValue({ doc: mockDoc });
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
      .mockResolvedValueOnce({ data: () => ({ role: "reader" }) });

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
});
