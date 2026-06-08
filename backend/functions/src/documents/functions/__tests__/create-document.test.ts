import { CallableRequest } from "firebase-functions/v2/https";
import { createDocumentLogic } from "../create-document";
import { createDocumentFromMarkdownFileLogic } from "../create-document-from-markdown-file";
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

describe("document creation callables", () => {
  let mockTx: { get: jest.Mock; set: jest.Mock };
  let mockDocRef: { id: string; collection: jest.Mock };
  let mockVersionRef: { id: string };

  beforeEach(() => {
    jest.clearAllMocks();
    mockVersionRef = { id: "ver-1" };
    mockTx = { get: jest.fn(), set: jest.fn() };
    const mockRunTransaction = jest.fn().mockImplementation(async (cb: Function) => cb(mockTx));

    const mockVersionsCollection = { doc: jest.fn().mockReturnValue(mockVersionRef) };
    mockDocRef = { id: "doc-1", collection: jest.fn().mockReturnValue(mockVersionsCollection) };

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

  it("creates a new blank document with initial version", async () => {
    const result = await createDocumentLogic(makeRequest({ name: "Nuevo documento" }));

    expect(result.document).toMatchObject({
      id: "doc-1",
      title: "Nuevo documento",
      category: "Documentación",
      parentId: "",
      markdownContent: "# Nuevo documento\n\nEmpezá a escribir acá.",
      ownerId: "uid-1",
      ownerName: "Ana García",
      createdBy: "Ana García",
      updatedBy: "Ana García",
      status: "Borrador",
      currentVersionId: "ver-1",
      versionNumber: 0,
      versionLabel: "v0.0",
    });
    expect(mockTx.set).toHaveBeenCalledTimes(2);
  });

  it("creates a document from a markdown file", async () => {
    const result = await createDocumentFromMarkdownFileLogic(
      makeRequest({
        name: "Guía",
        markdownContent: "# Hola",
        category: "Guías",
      }),
    );

    expect(result.document).toMatchObject({
      id: "doc-1",
      title: "Guía",
      category: "Guías",
      markdownContent: "# Hola",
      ownerId: "uid-1",
      ownerName: "Ana García",
      status: "Borrador",
      currentVersionId: "ver-1",
      versionNumber: 0,
      versionLabel: "v0.0",
    });
  });

  it("throws invalid-argument when name is missing", async () => {
    await expect(createDocumentLogic(makeRequest({}))).rejects.toThrow(AppError);
  });
});
