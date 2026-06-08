import { CallableRequest } from "firebase-functions/v2/https";
import { moveDocumentToFolderLogic } from "../move-document-to-folder";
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

describe("moveDocumentToFolderLogic", () => {
  let mockTx: { get: jest.Mock; update: jest.Mock };
  let mockDocumentRef: object;

  beforeEach(() => {
    jest.clearAllMocks();
    mockDocumentRef = {};
    mockTx = { get: jest.fn(), update: jest.fn() };
    const mockRunTransaction = jest.fn().mockImplementation(async (cb: Function) => cb(mockTx));

    const mockDocumentsCollection = {
      doc: jest
        .fn()
        .mockReturnValueOnce(mockDocumentRef)
        .mockReturnValueOnce({ id: "folder-target" }),
    };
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

  it("moves a document into a folder and updates category", async () => {
    mockTx.get
      .mockResolvedValueOnce({
        exists: true,
        data: () => ({ isFolder: false, ownerId: "uid-1", isLocked: false, isDeleted: false }),
      })
      .mockResolvedValueOnce({ data: () => ({ role: "editor" }) })
      .mockResolvedValueOnce({
        exists: true,
        data: () => ({
          isFolder: true,
          ownerId: "uid-1",
          title: "Guías",
          isDeleted: false,
          folderScope: "personal",
        }),
      });

    const result = await moveDocumentToFolderLogic(
      makeRequest({ documentId: "doc-1", folderId: "folder-target", category: "Guías" }),
    );

    expect(result).toEqual({ success: true });
    expect(mockTx.update).toHaveBeenCalledWith(
      mockDocumentRef,
      expect.objectContaining({
        parentId: "folder-target",
        category: "Guías",
        updatedBy: "Ana García",
        updatedByUid: "uid-1",
      }),
    );
  });

  it("throws invalid-argument when documentId is missing", async () => {
    await expect(moveDocumentToFolderLogic(makeRequest({ folderId: "folder-target" }))).rejects.toThrow(
      AppError,
    );
  });

  it("throws permission-denied when caller does not own the document", async () => {
    mockTx.get
      .mockResolvedValueOnce({
        exists: true,
        data: () => ({ isFolder: false, ownerId: "other-uid", isLocked: false, isDeleted: false }),
      })
      .mockResolvedValueOnce({ data: () => ({ role: "lector" }) });

    await expect(
      moveDocumentToFolderLogic(makeRequest({ documentId: "doc-1", folderId: "", category: "Documentación" })),
    ).rejects.toThrow("No tenés permisos para mover este documento");
  });

  it("throws permission-denied when non-admin tries to use a shared folder", async () => {
    mockTx.get
      .mockResolvedValueOnce({
        exists: true,
        data: () => ({ isFolder: false, ownerId: "uid-1", isLocked: false, isDeleted: false }),
      })
      .mockResolvedValueOnce({ data: () => ({ role: "editor" }) })
      .mockResolvedValueOnce({
        exists: true,
        data: () => ({
          isFolder: true,
          ownerId: "admin-uid",
          title: "Compartidos",
          isDeleted: false,
          folderScope: "shared",
        }),
      });

    await expect(
      moveDocumentToFolderLogic(
        makeRequest({ documentId: "doc-1", folderId: "folder-target", category: "Guías" }),
      ),
    ).rejects.toThrow("No tenés permisos para usar esta carpeta");
  });
});
