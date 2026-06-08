import { CallableRequest } from "firebase-functions/v2/https";
import { createFolderLogic } from "../create-folder";
import { getAdminFirestore } from "../../../core/firebase/admin-app";
import { AppError } from "../../../shared/errors/app-error";

jest.mock("../../../core/firebase/admin-app.js", () => ({
  getAdminFirestore: jest.fn(),
}));

jest.mock("../../../shared/users/get-user-full-name.js", () => ({
  getUserFullName: jest.fn().mockResolvedValue("Ana García"),
}));

jest.mock("../../../shared/auth/assert-admin.js", () => ({
  assertAdmin: jest.fn().mockResolvedValue({ uid: "uid-1" }),
}));

const makeRequest = (data: object, uid = "uid-1") =>
  ({ auth: { uid, token: {} }, data }) as unknown as CallableRequest;

describe("createFolderLogic", () => {
  let mockTx: { get: jest.Mock; set: jest.Mock };
  let mockFolderRef: object;

  beforeEach(() => {
    jest.clearAllMocks();
    mockFolderRef = { id: "folder-new" };
    mockTx = { get: jest.fn(), set: jest.fn() };
    const mockRunTransaction = jest.fn().mockImplementation(async (cb: Function) => cb(mockTx));

    const mockDocumentsCollection = {
      doc: jest
        .fn()
        .mockReturnValueOnce(mockFolderRef)
        .mockReturnValueOnce({ id: "folder-parent" }),
    };

    const mockUsersCollection = { doc: jest.fn().mockReturnValue({ id: "user-uid-1" }) };

    (getAdminFirestore as jest.Mock).mockReturnValue({
      collection: jest.fn().mockImplementation((name: string) => {
        if (name === "documents") return mockDocumentsCollection;
        if (name === "users") return mockUsersCollection;
        return {};
      }),
      runTransaction: mockRunTransaction,
    });
  });

  it("creates a folder at root with backend-derived owner metadata", async () => {
    mockTx.get.mockResolvedValue({ data: () => ({ role: "editor" }) });

    const result = await createFolderLogic(makeRequest({ name: "Guías", parentId: "" }));

    expect(result).toEqual({ success: true });
    expect(mockTx.set).toHaveBeenCalledWith(
      mockFolderRef,
      expect.objectContaining({
        title: "Guías",
        isFolder: true,
        parentId: "",
        folderScope: "personal",
        ownerId: "uid-1",
        ownerName: "Ana García",
        createdBy: "Ana García",
      }),
    );
  });

  it("inherits parent scope when creating a nested folder", async () => {
    mockTx.get
      .mockResolvedValueOnce({ data: () => ({ role: "editor" }) })
      .mockResolvedValueOnce({
        exists: true,
        data: () => ({
          isFolder: true,
          isDeleted: false,
          ownerId: "uid-1",
          folderScope: "shared",
        }),
      });

    const result = await createFolderLogic(
      makeRequest({ name: "Subcarpeta", parentId: "folder-parent", folderScope: "shared" }),
    );

    expect(result).toEqual({ success: true });
    expect(mockTx.set).toHaveBeenCalledWith(
      mockFolderRef,
      expect.objectContaining({ folderScope: "shared", parentId: "folder-parent" }),
    );
  });

  it("throws invalid-argument when folder scope mismatches parent scope", async () => {
    mockTx.get
      .mockResolvedValueOnce({ data: () => ({ role: "editor" }) })
      .mockResolvedValueOnce({
        exists: true,
        data: () => ({
          isFolder: true,
          isDeleted: false,
          ownerId: "uid-1",
          folderScope: "personal",
        }),
      });

    await expect(
      createFolderLogic(
        makeRequest({ name: "Subcarpeta", parentId: "folder-parent", folderScope: "shared" }),
      ),
    ).rejects.toThrow("debe coincidir con su carpeta padre");
  });

  it("throws invalid-argument when name is missing", async () => {
    await expect(createFolderLogic(makeRequest({ parentId: "" }))).rejects.toThrow(AppError);
  });

  it("throws not-found when parent folder does not exist", async () => {
    mockTx.get
      .mockResolvedValueOnce({ data: () => ({ role: "editor" }) })
      .mockResolvedValueOnce({ exists: false });

    await expect(
      createFolderLogic(makeRequest({ name: "Guías", parentId: "folder-parent" })),
    ).rejects.toThrow("Carpeta padre no encontrada");
  });
});

