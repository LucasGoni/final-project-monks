import { CallableRequest } from "firebase-functions/v2/https";
import { unlockDocumentLogic } from "../unlock-document";
import { getAdminFirestore } from "../../../core/firebase/admin-app";
import { AppError } from "../../../shared/errors/app-error";

jest.mock("../../../core/firebase/admin-app.js", () => ({
  getAdminFirestore: jest.fn(),
}));

const makeRequest = (data: object, uid = "uid-1") =>
  ({ auth: { uid, token: {} }, data }) as unknown as CallableRequest;

describe("unlockDocumentLogic", () => {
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

  it("unlocks a document locked by the current user", async () => {
    mockTx.get.mockResolvedValue({
      exists: true,
      data: () => ({ isLocked: true, lockedByUserId: "uid-1", lockedAt: null }),
    });

    const result = await unlockDocumentLogic(makeRequest({ documentId: "doc-1" }));

    expect(result).toEqual({ success: true });
    expect(mockTx.update).toHaveBeenCalledWith(
      mockDocRef,
      expect.objectContaining({ isLocked: false, lockedByUserId: null })
    );
  });

  it("returns success without updating when document is already unlocked", async () => {
    mockTx.get.mockResolvedValue({
      exists: true,
      data: () => ({ isLocked: false }),
    });

    const result = await unlockDocumentLogic(makeRequest({ documentId: "doc-1" }));

    expect(result).toEqual({ success: true });
    expect(mockTx.update).not.toHaveBeenCalled();
  });

  it("throws invalid-argument when documentId is missing", async () => {
    await expect(unlockDocumentLogic(makeRequest({}))).rejects.toThrow(AppError);
  });

  it("throws not-found when document does not exist", async () => {
    mockTx.get.mockResolvedValue({ exists: false });

    await expect(unlockDocumentLogic(makeRequest({ documentId: "doc-1" }))).rejects.toThrow(
      "Documento no encontrado"
    );
  });

  it("throws permission-denied when locked by a different user", async () => {
    mockTx.get.mockResolvedValue({
      exists: true,
      data: () => ({ isLocked: true, lockedByUserId: "other-uid", lockedAt: null }),
    });

    await expect(unlockDocumentLogic(makeRequest({ documentId: "doc-1" }))).rejects.toThrow(
      "No podés desbloquear este documento"
    );
  });
});
