import { getUserFullName } from "../get-user-full-name";
import { getAdminFirestore } from "../../../core/firebase/admin-app";

jest.mock("../../../core/firebase/admin-app.js", () => ({
  getAdminFirestore: jest.fn(),
}));

describe("getUserFullName", () => {
  it("returns fullName when user document exists", async () => {
    const mockGet = jest.fn().mockResolvedValue({ data: () => ({ fullName: "Juan Pérez" }) });
    const mockDoc = jest.fn().mockReturnValue({ get: mockGet });
    const mockCollection = jest.fn().mockReturnValue({ doc: mockDoc });
    const mockDb = { collection: mockCollection };

    (getAdminFirestore as jest.Mock).mockReturnValue(mockDb);

    const result = await getUserFullName(mockDb as any, "uid-1");

    expect(result).toBe("Juan Pérez");
    expect(mockCollection).toHaveBeenCalledWith("users");
    expect(mockDoc).toHaveBeenCalledWith("uid-1");
  });

  it("returns empty string when user document has no fullName", async () => {
    const mockGet = jest.fn().mockResolvedValue({ data: () => ({}) });
    const mockDoc = jest.fn().mockReturnValue({ get: mockGet });
    const mockCollection = jest.fn().mockReturnValue({ doc: mockDoc });
    const mockDb = { collection: mockCollection };

    (getAdminFirestore as jest.Mock).mockReturnValue(mockDb);

    const result = await getUserFullName(mockDb as any, "uid-2");

    expect(result).toBe("");
  });
});
