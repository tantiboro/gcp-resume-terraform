# import functions_framework
# from google.cloud import firestore

# # Initialize Firestore client
# db = firestore.Client(project='your-gcp-project-id')
# # Initialize Firestore client. It will automatically detect the project ID.
# db = firestore.Client()

# @functions_framework.http
# def increment_visitor_count(request):
#     # Set CORS headers for preflight requests
#     if request.method == 'OPTIONS':
#         headers = {
#             'Access-Control-Allow-Origin': '*', # Or specify your domain for better security
#             'Access-Control-Allow-Methods': 'POST',
#             'Access-Control-Allow-Headers': 'Content-Type',
#             'Access-Control-Max-Age': '3600'
#         }
#         return ('', 204, headers)

#     # Set CORS headers for the main request
#     headers = {
#         'Access-Control-Allow-Origin': '*'
#     }

#     # Firestore transaction to safely increment the counter
#     doc_ref = db.collection('resume-data').document('visitor-counter')

#     @firestore.transactional
#     def update_in_transaction(transaction, doc_ref):
#         snapshot = doc_ref.get(transaction=transaction)
#         if not snapshot.exists:
#             current_count = 0
#         else:
#             current_count = snapshot.get('count')

#         new_count = current_count + 1
#         transaction.set(doc_ref, {'count': new_count})
#         return new_count

#     transaction = db.transaction()
#     count = update_in_transaction(transaction, doc_ref)

#     return ({'count': count}, 200, headers)

# from google.cloud import firestore

def visitor_counter(request):
    """An HTTP-triggered cloud function that updates and returns a visitor count."""
    
    # Set CORS headers to allow requests from any origin
    # This is crucial for your website's JavaScript to be able to call the function
    headers = {
        'Access-Control-Allow-Origin': '*'
    }

    db = firestore.Client()
    doc_ref = db.collection('visitor-count').document('resume-views')

    try:
        doc = doc_ref.get()
        if doc.exists:
            current_count = doc.to_dict()['count']
            new_count = current_count + 1
            doc_ref.update({'count': new_count})
            
            # Return the new count as a string, with the success code and headers
            return (str(new_count), 200, headers)
        else:
            # If the document doesn't exist, return an error
            return ('Document not found', 404, headers)
    except Exception as e:
        # Handle any other errors
        return (str(e), 500, headers)