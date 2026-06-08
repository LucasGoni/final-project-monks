import { CallableRequest } from "firebase-functions/v2/https";
import { renameFolderLogic } from "../rename-folder";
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

describe("renameFolderLogic", () => {
  let mockTx: { get: jest.Mock; update: jest.Mock };
  let mockFolderRef: object;

  beforeEach(() => {
    jest.clearAllMocks();
    mockFolderRef = {};
    mockTx = { get: jest.fn(), update: jest.fn() };
    const mockRunTransaction = jest.fn().mockImplementation(async (cb: Function) => cb(mockTx));

    const mockDocumentsCollection = { doc: jest.fn().mockReturnValue(mockFolderRef) };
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

  it("renames a folder and updates metadata", async () => {
    mockTx.get
      .mockResolvedValueOnce({ exists: true, data: () => ({ isFolder: true, ownerId: "uid-1", title: "Antiguo" }) })
      .mockResolvedValueOnce({ data: () => ({ role: "editor" }) });

    const result = await renameFolderLogic(
      makeRequest({ folderId: "folder-1", newName: "Nuevo nombre" }),
    );

    expect(result).toEqual({ success: true });
    expect(mockTx.update).toHaveBeenCalledWith(
      mockFolderRef,
      expect.objectContaining({
        title: "Nuevo nombre",
        updatedBy: "Ana García",
        updatedByUid: "uid-1",
      }),
    );
  });

  it("throws invalid-argument when parameters are missing", async () => {
    await expect(renameFolderLogic(makeRequest({}))).rejects.toThrow(AppError);
  });

  it("throws permission-denied when caller does not own the folder", async () => {
    mockTx.get
      .mockResolvedValueOnce({
        exists: true,
        data: () => ({
          isFolder: true,
          ownerId: "other-uid",
          folderScope: "shared",
        }),
      })
      .mockResolvedValueOnce({ data: () => ({ role: "lector" }) });

    await expect(
      renameFolderLogic(makeRequest({ folderId: "folder-1", newName: "Nuevo nombre" })),
    ).rejects.toThrow("No tenés permisos para renombrar esta carpeta");
  });

  it("allows admins to rename shared folders", async () => {
    mockTx.get
      .mockResolvedValueOnce({
        exists: true,
        data: () => ({
          isFolder: true,
          ownerId: "other-uid",
          folderScope: "shared",
          title: "Compartidos",
        }),
      })
      .mockResolvedValueOnce({ data: () => ({ role: "admin" }) });

    const result = await renameFolderLogic(
      makeRequest({ folderId: "folder-1", newName: "Nuevo compartido" }, "admin-uid"),
    );

    expect(result).toEqual({ success: true });
    expect(mockTx.update).toHaveBeenCalledWith(
      mockFolderRef,
      expect.objectContaining({
        title: "Nuevo compartido",
      }),
    );
  });
});
