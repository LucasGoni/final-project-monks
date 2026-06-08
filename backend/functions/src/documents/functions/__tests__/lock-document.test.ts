import { CallableRequest } from "firebase-functions/v2/https";
import { lockDocumentLogic } from "../lock-document";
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

describe("lockDocumentLogic", () => {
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

  it("locks an unlocked document", async () => {
    mockTx.get
      .mockResolvedValueOnce({ data: () => ({ isLocked: false, ownerId: "uid-1" }) })
      .mockResolvedValueOnce({ data: () => ({ role: "editor" }) });

    const result = await lockDocumentLogic(makeRequest({ documentId: "doc-1" }));

    expect(result).toEqual({ success: true });
    expect(mockTx.update).toHaveBeenCalledWith(
      mockDocRef,
      expect.objectContaining({ isLocked: true, lockedByUserId: "uid-1", lockedByFullName: "Ana García" })
    );
  });

  it("re-locks a document already locked by the same user", async () => {
    mockTx.get
      .mockResolvedValueOnce({
        data: () => ({ isLocked: true, lockedByUserId: "uid-1", lockedAt: null, ownerId: "uid-1" }),
      })
      .mockResolvedValueOnce({ data: () => ({ role: "editor" }) });

    const result = await lockDocumentLogic(makeRequest({ documentId: "doc-1" }));

    expect(result).toEqual({ success: true });
  });

  it("throws invalid-argument when documentId is missing", async () => {
    await expect(lockDocumentLogic(makeRequest({}))).rejects.toThrow(AppError);
  });

  it("throws not-found when document does not exist", async () => {
    mockTx.get.mockResolvedValue({ data: () => undefined });

    await expect(lockDocumentLogic(makeRequest({ documentId: "doc-1" }))).rejects.toThrow("Documento no encontrado");
  });

  it("throws failed-precondition when document is locked by another user", async () => {
    mockTx.get
      .mockResolvedValueOnce({
        data: () => ({ isLocked: true, lockedByUserId: "other-uid", lockedAt: null, ownerId: "uid-1" }),
      })
      .mockResolvedValueOnce({ data: () => ({ role: "editor" }) });

    await expect(lockDocumentLogic(makeRequest({ documentId: "doc-1" }))).rejects.toThrow(
      "Documento en edición por otro usuario"
    );
  });
});
