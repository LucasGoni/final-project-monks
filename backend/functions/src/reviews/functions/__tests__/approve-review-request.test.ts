import { CallableRequest } from 'firebase-functions/v2/https';
import { approveReviewRequestLogic } from '../approve-review-request';
import { getAdminFirestore } from '../../../core/firebase/admin-app';
import { AppError } from '../../../shared/errors/app-error';

jest.mock('../../../core/firebase/admin-app.js', () => ({
  getAdminFirestore: jest.fn(),
}));

jest.mock('../../../shared/auth/assert-admin.js', () => ({
  assertAdmin: jest.fn().mockResolvedValue({ uid: 'admin-uid' }),
}));

const makeRequest = (data: object) =>
  ({ auth: { uid: 'admin-uid', token: {} }, data }) as unknown as CallableRequest;

const mockReviewRef = { _id: 'review-ref' };
const mockReviewedVersionRef = { _id: 'reviewed-version-ref' };
const mockDocumentRef = {
  _id: 'document-ref',
  collection: jest.fn().mockReturnValue({
    doc: jest.fn().mockReturnValue(mockReviewedVersionRef),
  }),
};

describe('approveReviewRequestLogic', () => {
  let mockTx: { get: jest.Mock; update: jest.Mock };
  let mockDoc: jest.Mock;

  beforeEach(() => {
    jest.clearAllMocks();
    mockTx = { get: jest.fn(), update: jest.fn() };
    mockDoc = jest.fn();
    mockDocumentRef.collection = jest.fn().mockReturnValue({
      doc: jest.fn().mockReturnValue(mockReviewedVersionRef),
    });
    const mockRunTransaction = jest.fn().mockImplementation(async (cb: Function) => cb(mockTx));
    const mockCollection = jest.fn().mockReturnValue({ doc: mockDoc });
    (getAdminFirestore as jest.Mock).mockReturnValue({
      collection: mockCollection,
      runTransaction: mockRunTransaction,
    });
  });

  it('returns success when review is Pendiente', async () => {
    mockDoc.mockReturnValueOnce(mockReviewRef).mockReturnValueOnce(mockDocumentRef);

    const mockReviewSnap = {
      exists: true,
      data: () => ({ status: 'Pendiente', documentId: 'doc-1', reviewedVersionId: 'ver-2' }),
    };
    const mockDocSnap = {
      exists: true,
      data: () => ({ markdownContent: 'Hello World', currentVersionId: 'ver-3' }),
    };
    const mockReviewedVersionSnap = {
      exists: true,
      data: () => ({ markdownContent: 'Reviewed version content' }),
    };

    mockTx.get.mockImplementation((ref) => {
      if (ref === mockReviewRef) return Promise.resolve(mockReviewSnap);
      if (ref === mockDocumentRef) return Promise.resolve(mockDocSnap);
      if (ref === mockReviewedVersionRef) return Promise.resolve(mockReviewedVersionSnap);
      return Promise.reject(new Error(`Unexpected tx.get ref: ${JSON.stringify(ref)}`));
    });

    const result = await approveReviewRequestLogic(makeRequest({ reviewId: 'rev-1' }));

    expect(result).toEqual({ success: true });
    expect(mockTx.update).toHaveBeenCalledTimes(2);
    expect(mockTx.update).toHaveBeenNthCalledWith(
      1,
      mockReviewRef,
      expect.objectContaining({ status: 'Aprobada', decidedAt: expect.anything() }),
    );
    expect(mockTx.update).toHaveBeenNthCalledWith(
      2,
      mockDocumentRef,
      expect.objectContaining({
        status: 'Publicado',
        publishedMarkdownContent: 'Reviewed version content',
        publishedVersionId: 'ver-2',
        updatedAt: expect.anything(),
      }),
    );
  });

  it('throws invalid-argument when reviewId is missing', async () => {
    await expect(approveReviewRequestLogic(makeRequest({}))).rejects.toThrow(AppError);
    await expect(approveReviewRequestLogic(makeRequest({}))).rejects.toThrow('Falta reviewId');
  });

  it('throws not-found when review does not exist', async () => {
    mockDoc.mockReturnValueOnce(mockReviewRef);
    mockTx.get.mockResolvedValueOnce({ exists: false });

    await expect(
      approveReviewRequestLogic(makeRequest({ reviewId: 'rev-1' })),
    ).rejects.toThrow('Review no encontrada');
  });

  it('throws failed-precondition when review is already decided', async () => {
    mockDoc.mockReturnValueOnce(mockReviewRef);
    mockTx.get.mockResolvedValueOnce({
      exists: true,
      data: () => ({ status: 'Aprobada' }),
    });

    await expect(
      approveReviewRequestLogic(makeRequest({ reviewId: 'rev-1' })),
    ).rejects.toThrow('La review ya fue decidida');
  });

  it('throws invalid-argument when review has no documentId', async () => {
    mockDoc.mockReturnValueOnce(mockReviewRef);
    mockTx.get.mockResolvedValueOnce({
      exists: true,
      data: () => ({ status: 'Pendiente' }),
    });

    await expect(
      approveReviewRequestLogic(makeRequest({ reviewId: 'rev-1' })),
    ).rejects.toThrow('La review no tiene documentId');
  });

  it('throws failed-precondition when review has no reviewedVersionId', async () => {
    mockDoc.mockReturnValueOnce(mockReviewRef).mockReturnValueOnce(mockDocumentRef);

    mockTx.get.mockImplementation((ref) => {
      if (ref === mockReviewRef) {
        return Promise.resolve({
          exists: true,
          data: () => ({ status: 'Pendiente', documentId: 'doc-1' }),
        });
      }
      if (ref === mockDocumentRef) {
        return Promise.resolve({
          exists: true,
          data: () => ({ markdownContent: 'Hello World' }),
        });
      }
      return Promise.reject(new Error(`Unexpected ref`));
    });

    await expect(
      approveReviewRequestLogic(makeRequest({ reviewId: 'rev-1' })),
    ).rejects.toThrow(
      'La solicitud de revisión no tiene una versión asociada. Reenviá el documento a revisión.',
    );
  });

  it('throws failed-precondition when reviewed version does not exist', async () => {
    mockDoc.mockReturnValueOnce(mockReviewRef).mockReturnValueOnce(mockDocumentRef);

    mockTx.get.mockImplementation((ref) => {
      if (ref === mockReviewRef) {
        return Promise.resolve({
          exists: true,
          data: () => ({
            status: 'Pendiente',
            documentId: 'doc-1',
            reviewedVersionId: 'ver-2',
          }),
        });
      }
      if (ref === mockDocumentRef) {
        return Promise.resolve({
          exists: true,
          data: () => ({ markdownContent: 'Hello World' }),
        });
      }
      if (ref === mockReviewedVersionRef) {
        return Promise.resolve({ exists: false });
      }
      return Promise.reject(new Error(`Unexpected ref`));
    });

    await expect(
      approveReviewRequestLogic(makeRequest({ reviewId: 'rev-1' })),
    ).rejects.toThrow(
      'La versión asociada a la revisión no existe. Reenviá el documento a revisión.',
    );
  });

  it('throws failed-precondition when reviewed version has empty content', async () => {
    mockDoc.mockReturnValueOnce(mockReviewRef).mockReturnValueOnce(mockDocumentRef);

    mockTx.get.mockImplementation((ref) => {
      if (ref === mockReviewRef) {
        return Promise.resolve({
          exists: true,
          data: () => ({
            status: 'Pendiente',
            documentId: 'doc-1',
            reviewedVersionId: 'ver-2',
          }),
        });
      }
      if (ref === mockDocumentRef) {
        return Promise.resolve({
          exists: true,
          data: () => ({ markdownContent: 'Hello World' }),
        });
      }
      if (ref === mockReviewedVersionRef) {
        return Promise.resolve({
          exists: true,
          data: () => ({ markdownContent: '   ' }),
        });
      }
      return Promise.reject(new Error(`Unexpected ref`));
    });

    await expect(
      approveReviewRequestLogic(makeRequest({ reviewId: 'rev-1' })),
    ).rejects.toThrow(
      'La versión asociada a la revisión no tiene contenido publicable.',
    );
  });

  it('throws not-found when document does not exist', async () => {
    mockDoc.mockReturnValueOnce(mockReviewRef).mockReturnValueOnce(mockDocumentRef);

    mockTx.get.mockImplementation((ref) => {
      if (ref === mockReviewRef) {
        return Promise.resolve({
          exists: true,
          data: () => ({ status: 'Pendiente', documentId: 'doc-1' }),
        });
      }
      if (ref === mockDocumentRef) return Promise.resolve({ exists: false });
      return Promise.reject(new Error('Unexpected ref'));
    });

    await expect(
      approveReviewRequestLogic(makeRequest({ reviewId: 'rev-1' })),
    ).rejects.toThrow('Documento no encontrado');
  });
});
