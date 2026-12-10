/// Every user-facing string. Append new entries; don't rename existing
/// ones (other screens may depend on them).
class AppStrings {
  AppStrings._();

  // ---- Clinical dashboard ----
  static const String todaysSales = "Today's sales";
  static const String quickActions = 'Quick actions';
  static const String needsAttention = 'Needs attention';
  static const String customerDues = 'Customer dues';
  static const String noDues = 'No dues to collect';
  static const String inStock = 'in stock';

  // ---- Brand ----
  static const String tagline = "Smart POS for pharmacies & drug stores";
  static const String poweredBy = 'Powered by Pharmacy POS';
  static const String headline = "Run your\npharmacy Smartly";
  static const String hi = 'Hi';
  static const String hiThere = 'Hi there';
  static const String yourShop = "Your pharmacy";

  // ---- Navigation / sections ----
  static const String home = 'Home';
  static const String products = "Medicines";
  static const String sell = 'Sell';
  static const String invoices = 'Invoices';
  static const String more = 'More';
  static const String customers = 'Customers';
  static const String expenses = 'Expenses';
  static const String expense = 'Expense';
  static const String employees = 'Employees';
  static const String reports = 'Reports';
  static const String salesReport = 'Sales Report';
  static const String shopSettings = "Pharmacy settings";
  static const String settings = 'Settings';
  static const String manage = 'Manage';
  static const String insights = 'Insights';
  static const String storeOverview = "Pharmacy overview";
  static const String recentSales = 'Recent sales';
  static const String purchaseHistory = 'Purchase history';

  // ---- Generic actions ----
  static const String add = 'Add';
  static const String newLabel = 'New';
  static const String update = 'Update';
  static const String delete = 'Delete';
  static const String cancel = 'Cancel';
  static const String clear = 'Clear';
  static const String done = 'Done';
  static const String retry = 'Retry';
  static const String search = 'Search';
  static const String scan = 'Scan barcode';
  static const String print = 'Print';
  static const String share = 'Share';
  static const String call = 'Call';
  static const String seeAll = 'See all';
  static const String fullReport = 'Full report';
  static const String saveChanges = 'Save changes';
  static const String exportPdf = 'Export PDF';
  static const String alerts = 'Alerts';
  static const String track = 'Track spending';
  static const String change = 'Change';
  static const String none = 'None';

  // ---- Filters / periods ----
  static const String all = 'All';
  static const String today = 'Today';
  static const String yesterday = 'Yesterday';
  static const String last7Days = 'Last 7 days';
  static const String last30Days = 'Last 30 days';
  static const String thisMonth = 'This month';
  static const String lastMonth = 'Last month';
  static const String last3Months = 'Last 3 months';
  static const String custom = 'Custom';
  static const String withDue = 'With due';
  static const String noMatches = 'Nothing matches your search';

  // ---- Dashboard ----
  static const String todaySales = 'Sales';
  static const String orders = 'Orders';
  static const String profit = 'Profit';
  static const String items = 'items';
  static const String people = 'people';
  static const String stockHealthy = "Medicine stock looks healthy";
  static const String lowStockItems = "medicines low on stock";
  static const String lowStockAlerts = 'Low stock alerts';
  static const String allStocked = "All medicines are well stocked";
  static const String alertAt = 'Alert at';
  static const String noSalesYet = "No sales yet — your first medicine sale will show up here.";
  static const String setupShopTitle = "Set up your pharmacy";
  static const String setupShopMessage = "Add pharmacy name, phone and drug licence for receipts";

  // ---- Products ----
  static const String product = "Medicine";
  static const String addProduct = "Add medicine";
  static const String addProducts = "Add medicines";
  static const String editProduct = "Edit medicine";
  static const String saveProduct = "Save medicine";
  static const String basicInfo = 'Basic info';
  static const String productName = "Brand / medicine name";
  static const String productNameHint = "e.g. Napa 500, Seclo 20, Ace Plus";
  static const String category = "Dosage form";
  static const String barcodeOptional = 'Barcode (optional)';
  static const String barcodeHint = 'Type or scan';
  static const String pricing = 'Pricing';
  static const String sellingPrice = 'Selling price';
  static const String costPrice = 'Cost price';
  static const String profitPerUnit = 'Profit per unit';
  static const String stock = 'Stock';
  static const String unit = 'Unit';
  static const String trackStock = 'Track stock';
  static const String trackStockHint = "Turn off for services (e.g. BP check, injection push)";
  static const String openingStock = 'Opening stock';
  static const String currentStock = 'Current stock';
  static const String lowStockAlert = 'Low stock alert';
  static const String expiryDateOptional = "Expiry date";
  static const String expiryDateHint = "Printed on the strip / box";
  static const String expired = 'Expired';
  static const String expiringSoon = 'Expiring soon';
  static const String expires = 'Exp';
  static const String lowStock = 'Low stock';
  static const String outOfStock = 'Out of stock';
  static const String left = 'left';
  static const String adjustStock = 'Adjust stock';
  static const String addStock = 'Add stock';
  static const String removeStock = 'Remove';
  static const String quantity = 'Quantity';
  static const String stockAfter = 'Stock after update';
  static const String updateStock = 'Update stock';
  static const String stockUpdated = 'Stock updated';
  static const String productAdded = "Medicine added";
  static const String productUpdated = "Medicine updated";
  static const String productDeleted = "Medicine deleted";
  static const String deleteProductTitle = "Delete medicine?";
  static const String deleteProductMessage = "will be removed from your medicine list. Past invoices are kept.";
  static const String searchProductsHint = "Search brand, generic, company or barcode";
  static const String noProductsTitle = "No medicines yet";
  static const String noProductsMessage = "Add medicines one by one, or pick them from the built-in medicine database.";
  static const String noProductsSellMessage = "Add medicines to start selling, or use a custom item.";

  // ---- Sell / checkout ----
  static const String newSale = "New bill";
  static const String newSaleSubtitle = "Tap a medicine to add · hold to set quantity";
  static const String customItem = 'Custom item';
  static const String customItemHint = "e.g. BP check, Injection push, Bandage";
  static const String itemName = 'Item name';
  static const String price = 'Price';
  static const String unitPrice = 'Unit price';
  static const String qty = 'Qty';
  static const String addToSale = 'Add to sale';
  static const String added = 'Added';
  static const String isOutOfStock = 'is out of stock';
  static const String onlyInStock = 'Only';
  static const String cartEmptyTitle = "No medicines in the bill";
  static const String cartEmptyHint = "Search or scan medicines to add them";
  static const String checkout = 'Checkout';
  static const String clearCartTitle = "Clear bill?";
  static const String clearCartMessage = "All medicines in this bill will be removed.";
  static const String selectCustomer = 'Select customer';
  static const String tapToSelectCustomer = 'Tap to select or add a customer';
  static const String walkInCustomer = 'Walk-in customer';
  static const String servedBy = 'Served by';
  static const String discount = 'Discount';
  static const String payment = 'Payment';
  static const String amountReceived = 'Amount received';
  static const String advancePaid = 'Advance paid (optional)';
  static const String changeToReturn = 'Change to return';
  static const String dueAmount = 'Due amount';
  static const String note = 'Note';
  static const String saleNoteHint = "Doctor / prescription note for this sale";
  static const String completeSale = 'Complete sale';
  static const String saleCompleted = 'Sale completed!';
  static const String viewInvoice = 'View invoice';
  static const String subtotal = 'Subtotal';
  static const String total = 'Total';
  static const String paid = 'Paid';
  static const String due = 'Due';
  static const String partiallyPaid = 'Due pending';

  // ---- Payment methods ----
  static const String paymentCash = 'Cash';
  static const String paymentCard = 'Card';
  static const String paymentMobile = 'Mobile banking';
  static const String paymentCredit = 'Due (credit)';
  static const String paidWith = 'Paid with';

  // ---- Barcode ----
  static const String scanHint = 'Point the camera at a barcode';
  static const String scanContinuousHint = "Scan medicines one after another — each scan adds to the bill";
  static const String noProductForCode = "No medicine for";

  // ---- Invoices ----
  static const String invoice = 'Invoice';
  static const String date = 'Date';
  static const String customer = 'Customer';
  static const String receivePayment = 'Receive payment';
  static const String paymentReceived = 'Payment received';
  static const String voidLabel = 'Void';
  static const String voidInvoiceTitle = 'Void this invoice?';
  static const String voidInvoiceMessage =
      'The invoice is deleted, items go back into stock and the customer\'s totals are reversed.';
  static const String invoiceVoided = 'Invoice voided';
  static const String invoiceNotFound = 'Invoice not found';
  static const String searchInvoicesHint = 'Search invoice no, customer or phone';
  static const String noInvoicesTitle = 'No invoices yet';
  static const String noInvoicesMessage = 'Completed sales appear here with their receipts.';

  // ---- Customers ----
  static const String newCustomer = 'New customer';
  static const String addCustomer = 'Add customer';
  static const String editCustomer = 'Edit customer';
  static const String customerAdded = 'Customer added';
  static const String customerDeleted = 'Customer deleted';
  static const String customerNotFound = 'Customer not found';
  static const String deleteCustomerTitle = 'Delete customer?';
  static const String deleteCustomerMessage = 'The profile is removed. Past invoices keep the customer name.';
  static const String customerNameHint = 'Customer name';
  static const String searchCustomersHint = 'Search name or phone';
  static const String noCustomersTitle = 'No customers yet';
  static const String noCustomersMessage = "Save regular patients to track purchases, prescriptions and dues (baki).";
  static const String noPurchasesYet = 'No purchases yet';
  static const String spent = 'Spent';
  static const String visits = 'visits';
  static const String lastVisit = 'Last visit';
  static const String customersMenuHint = "Patients, purchase history, dues";

  // ---- Common form fields ----
  static const String fullName = 'Full name';
  static const String phone = 'Phone';
  static const String phoneHint = '01XXXXXXXXX';
  static const String email = 'Email';
  static const String emailOptional = 'Email (optional)';
  static const String emailHint = 'name@example.com';
  static const String address = 'Address';
  static const String addressOptional = 'Address (optional)';
  static const String noteOptional = 'Note (optional)';
  static const String titleOptional = 'Title (optional)';
  static const String amount = 'Amount';

  // ---- Expenses ----
  static const String newExpense = 'New expense';
  static const String addExpense = 'Add expense';
  static const String editExpense = 'Edit expense';
  static const String expenseAdded = 'Expense added';
  static const String expenseUpdated = 'Expense updated';
  static const String expenseDeleted = 'Expense deleted';
  static const String deleteExpenseTitle = 'Delete expense?';
  static const String expenseTitleHint = "e.g. Electricity bill, Pharmacist salary";
  static const String entries = 'Entries';
  static const String topCategory = 'Top';
  static const String noExpensesTitle = 'No expenses here';
  static const String noExpensesMessage = "Record rent, bills, medicine purchases and more.";
  static const String expensesMenuHint = 'Rent, bills, salaries, purchases';

  // ---- Employees ----
  static const String addEmployee = 'Add employee';
  static const String editEmployee = 'Edit employee';
  static const String employeeAdded = 'Employee added';
  static const String employeeUpdated = 'Employee updated';
  static const String employeeDeleted = 'Employee deleted';
  static const String deleteEmployeeTitle = 'Delete employee?';
  static const String deleteEmployeeMessage = 'will be removed. Past sales keep their name.';
  static const String profile = 'Profile';
  static const String role = 'Role';
  static const String active = 'Active';
  static const String inactive = 'Inactive';
  static const String activeHint = 'Inactive staff are hidden at checkout';
  static const String loginCredentials = 'Login credentials';
  static const String password = 'Password';
  static const String passwordHint = 'At least 6 characters';
  static const String newPasswordOptional = 'New password (optional)';
  static const String keepPasswordHint = 'Leave blank to keep the current one';
  static const String confirmPassword = 'Confirm password';
  static const String passwordSecurityNote =
      'Passwords are stored as a salted PBKDF2 hash — never as plain text.';
  static const String identityOptional = 'NID / document (optional)';
  static const String nidNumber = 'NID number';
  static const String nidHint = 'National ID number';
  static const String addDocumentPhoto = 'Add NID / document photo';
  static const String documentPhotoHint = 'Camera or gallery · optional';
  static const String takePhoto = 'Take photo';
  static const String chooseFromGallery = 'Choose from gallery';
  static const String removePhoto = 'Remove photo';
  static const String noEmployeesTitle = 'No employees yet';
  static const String noEmployeesMessage = 'Add staff to track who made each sale.';
  static const String employeesMenuHint = 'Staff, roles, credentials, NID';

  // ---- Reports ----
  static const String summary = 'Summary';
  static const String metric = 'Metric';
  static const String value = 'Value';
  static const String totalSales = 'Total sales';
  static const String sales = 'Sales';
  static const String avgOrder = 'Avg. order';
  static const String itemsSold = 'Items sold';
  static const String grossProfit = 'Gross profit';
  static const String netProfit = 'Net profit';
  static const String discounts = 'Discounts';
  static const String collected = 'Collected';
  static const String dueOutstanding = 'Due outstanding';
  static const String dailySales = 'Daily sales';
  static const String topProducts = "Top medicines";
  static const String paymentMethods = 'Payment methods';
  static const String expensesByCategory = 'Expenses by category';
  static const String method = 'Method';
  static const String revenue = 'Revenue';
  static const String noSalesInRange = 'No sales in this period';
  static const String noExpensesInRange = 'No expenses in this period';
  static const String reportsMenuHint = "Sales, profit, top medicines, PDF";

  // ---- Shop settings ----
  static const String shopProfile = "Pharmacy profile";
  static const String shopName = "Pharmacy name";
  static const String shopNameHint = "e.g. Shifa Pharmacy";
  static const String ownerName = 'Owner name';
  static const String businessType = "Pharmacy type";
  static const String receiptSettings = 'Receipt';
  static const String currencySymbol = 'Currency symbol';
  static const String invoiceFooter = 'Receipt footer';
  static const String settingsSaved = 'Settings saved';
  static const String shopSettingsMenuHint = "Logo, drug licence, invoice format, VAT, discount";

  // ---- Errors / validation ----
  static const String somethingWrong = 'Something went wrong';
  static const String errGeneric = 'Something went wrong. Please try again.';
  static const String errRequired = 'Required';
  static const String errEmail = 'Enter a valid email';
  static const String errPhone = 'Enter a valid phone number';
  static const String errNumber = 'Enter a number';
  static const String errPositive = 'Must be more than 0';
  static const String errNonNegative = 'Can\'t be negative';
  static const String errPasswordLength = 'At least 6 characters';
  static const String errPasswordMismatch = 'Passwords don\'t match';
  static const String errBarcodeTaken = "Another medicine already uses this barcode.";
  static const String errEmailTaken = 'An employee with this email already exists.';
  static const String errDueNeedsCustomer = 'Select a customer to sell on due (credit).';
  static const String errMoreThanDue = 'More than the due amount';
  static const String errCannotCall = 'Can\'t start a call on this device';
  static const String errImageTooLarge = 'Image is too large — try a closer, simpler photo.';
  static const String errImagePick = 'Couldn\'t open the camera or gallery.';
  static const String errPermission = 'Permission denied. Check your Firestore security rules.';
  static const String errUnavailable = 'No connection to the server. Changes will sync when you\'re back online.';
  static const String errNotFound = 'The requested data was not found.';
  static const String errAlreadyExists = 'This already exists.';
  static const String errTimeout = 'The request timed out. Please try again.';
  static const String errTooMany = 'Too many requests. Please try again shortly.';
  static const String errIndex = 'This query needs a Firestore index. Check the debug console for the link.';

  // ---- Login ----
  static const String welcomeBack = 'Welcome back';
  static const String loginSubtitle = 'Sign in with your employee account';
  static const String passwordInputHint = 'Your password';
  static const String signIn = 'Sign in';
  static const String logout = 'Log out';
  static const String logoutTitle = 'Log out?';
  static const String logoutMessage = 'You\'ll need your email and password to sign in again.';
  static const String signedInAs = 'Signed in as';
  static const String demoLoginHint = '';
  static const String errInvalidLogin = 'Wrong email or password.';
  static const String errAccountInactive = "This account is inactive. Ask the pharmacy owner.";

  // ---- Stock lots / expiry ----
  static const String stockLots = "Batches";
  static const String stockLotsHint = "Same medicine with different batches / expiry dates? Add a batch for each — sales use the soonest expiry first (FEFO).";
  static const String lot = "Batch";
  static const String addLot = "Add batch (different expiry)";
  static const String expiry = 'Expiry';
  static const String noExpiry = 'No expiry';
  static const String expiringFilter = 'Expiring';
  static const String onlyExpiredStock = 'only expired stock left';
  static const String writeOffExpired = 'Write off expired';
  static const String expiredWrittenOff = 'Expired stock written off';
  static const String newLotExpiryHint = "Expiry of this new batch";
  static const String removesSoonestFirst = 'soonest expiry removed first';
  static const String barcodeExistsTitle = 'Barcode already in use';
  static const String barcodeExistsMessage = "already has this barcode. Add this stock to it as a new batch (keeps its own expiry date)?";
  static const String addAsNewLot = "Add as new batch";
  static const String stockAddedTo = 'Stock added to';
  static const String errNothingToAdd = 'Enter a quantity to add, or use a different barcode.';

  // ---- Invoice output ----
  static const String invoiceTitle = 'INVOICE';
  static const String billTo = 'Bill to';
  static const String item = 'Item';
  static const String vat = 'VAT';
  static const String vatRegNo = 'BIN / VAT reg.';
  static const String vatCollected = 'VAT collected';
  static const String statusPaid = 'PAID';
  static const String statusDue = 'DUE';
  static const String getThisPos = 'Get this POS';
  static const String thermalReceipt = 'Thermal';
  static const String a4Invoice = 'A4 invoice';
  static const String sendOrPrint = 'Send or print invoice';
  static const String whatsApp = 'WhatsApp';
  static const String sendOnWhatsApp = 'Send on WhatsApp';
  static const String chooseChat = 'No phone saved — choose a chat';
  static const String sendByEmail = 'Send by email';
  static const String pdfAttached = 'PDF attached';
  static const String pdfAttachedNoEmail = 'No email saved — PDF attached';
  static const String sharePdf = 'Share PDF (A4)';
  static const String sharePdfHint = 'Send the PDF on WhatsApp, Messenger, Drive…';
  static const String printAs = 'Print as';
  static const String printOtherHint = 'One-off, without changing the default';
  static const String moreOptions = 'More';
  static const String errNoWhatsApp = "Couldn't open WhatsApp on this device.";

  // ---- Shop settings: invoice & sales rules ----
  static const String shopLogo = 'Shop logo';
  static const String shopLogoHint = 'Printed on invoices · square works best';
  static const String chooseLogo = 'Choose logo';
  static const String invoiceSettings = 'Invoice & printing';
static const String invoiceContent = 'What the invoice shows';  static const String invoiceContentHint = 'Applies to the receipt on screen, printed invoices, PDFs and WhatsApp / email messages.';  static const String showLogoOnInvoice = 'Show logo';  static const String showAddressOnInvoice = 'Show address';  static const String showPhoneOnInvoice = 'Show phone number';  static const String showEmailOnInvoice = 'Show email';  static const String noLogoYet = 'No logo added yet — add one under Shop profile';  static const String noAddressYet = 'No address added yet — add one under Shop profile';  static const String invoicePolicyLabel = 'Policies (optional)';  static const String invoicePolicyHint = "e.g. Medicines once sold are not returnable. Keep medicines away from children.";  static const String invoicePolicyTitle = 'Terms & policies';
  static const String printFormat = 'Print format';
  static const String thermalPrinter = 'Thermal printer';
  static const String a4Printer = 'A4 / PDF printer';
  static const String paperWidth = 'Paper width';
  static const String invoiceFormatHint = 'Invoices shared on WhatsApp or email are always A4 PDFs.';
  static const String salesRules = 'Sales rules';
  static const String allowDiscount = 'Allow discounts';
  static const String allowDiscountHint = 'Staff can give discounts at checkout (the owner always can)';
  static const String chargeVat = 'Charge VAT';
  static const String chargeVatHint = 'Added to every sale after discount';
  static const String vatRate = 'VAT rate';
  static const String vatRegNoOptional = 'BIN / VAT reg. (optional)';
  static const String errVatRate = 'Must be 100 or less';
  static const String ownerOnlyTitle = 'Owner only';
  static const String ownerOnlyMessage = "Ask the pharmacy owner to change these settings.";

  // ---- Subscription ----
  static const String subscription = 'Subscription';
  static const String subscriptionMenuHint = 'Your Pharmacy POS plan';
  static const String subExpiredRenew = 'Expired — tap to renew';
  static const String currentPlan = 'Current plan';
  static const String noPlanYet = 'No plan yet';
  static const String pickPlanBelow = 'Pick a plan below to keep using Pharmacy POS.';
  static const String subActive = 'Active';
  static const String subTrial = 'Free trial';
  static const String subExpired = 'Expired';
  static const String subNone = 'Not subscribed';
  static const String validTill = 'Valid till';
  static const String expiredOn = 'Expired on';
  static const String daysLeft = 'days left';
  static const String choosePlan = 'Choose a plan';
  static const String choosePlanHint = 'Pay by bKash / Nagad / bank — our team activates your plan right away.';
  static const String noPlans = "Plans aren't available right now";
  static const String perMonth = '/ month';
  static const String perYear = '/ year';
  static const String months = 'months';
  static const String subscribe = 'Subscribe';
  static const String renew = 'Renew this plan';
  static const String subscribeMessage = 'Hi Pharmacy POS team, I want to subscribe to the plan:';
  static const String salesHello = 'Hi Pharmacy POS team, I need help with my POS.';
  static const String needHelp = 'Need help?';
  static const String talkToSales = 'Plans, payment and support';
  static const String visitWebsite = 'Visit our website';
  static const String followUs = 'Follow us on Facebook';

  // ---- Onboarding / welcome ----
  static const String welcomeHeadline = "Run your pharmacy from your phone or tablet";
  static const String welcomeSubtitle = "Sell medicines, track batches & expiry and see your profit — even without internet.";
  static const String benefitSell = "Fast medicine billing with barcode scanning and printed receipts";
  static const String benefitStock = "Batch-wise stock, expiry alerts and low-stock reminders";
  static const String benefitReports = "Daily sales, profit, dues, supplier and expense reports";
  static const String createAccount = 'Create account';
  static const String chatOnWhatsApp = 'Chat with us on WhatsApp';
  static const String setupHelpMessage = "Hi Pharmacy POS team, I need help setting up my pharmacy.";

  // ---- Sign in / register ----
  static const String signInSubtitle = 'Owners and staff sign in here';
  static const String forgotPassword = 'Forgot password?';
  static const String resetEmailSent = 'Password reset email sent. Check your inbox.';
  static const String enterEmailFirst = 'Enter your email above first.';
  static const String noAccount = "Don't have an account?";
  static const String haveAccount = 'Already have an account?';
  static const String registerTitle = "Create your pharmacy";
  static const String stepAccount = 'Account';
  static const String stepShop = "Pharmacy";
  static const String registerAccountSubtitle = 'Your sign-in details';
  static const String registerShopSubtitle = "Tell us about your pharmacy";
  static const String finishSetupHint = "Finish setting up your pharmacy to continue.";
  static const String continueLabel = 'Continue';
  static const String back = 'Back';
  static const String yourName = 'Your name';
  static const String country = 'Country';
  static const String countryBangladesh = 'Bangladesh';
  static const String countryOther = 'Other';
  static const String countryIsoCode = 'Country code (2 letters)';
  static const String countryIsoHint = 'e.g. IN, US, AE';
  static const String dialCode = 'Dial code';
  static const String shopPhone = "Pharmacy phone";
  static const String agreePrefix = 'I agree to the ';
  static const String terms = 'Terms';
  static const String andWord = ' and ';
  static const String privacyPolicy = 'Privacy Policy';
  static const String signInAgreePrefix = 'By signing in you agree to our ';
  static const String errAgreeTerms = 'Please accept the Terms and Privacy Policy.';
  static const String errEmailInUse = 'An account with this email already exists. Sign in instead.';
  static const String errWeakPassword = 'Choose a stronger password (at least 6 characters).';
  static const String errNetwork = 'No internet connection. Please try again.';
  static const String errCountryCode = 'Enter a 2-letter country code';
  static const String errDialCode = 'Enter a dial code, e.g. +91';
  static const String errPageLoad = "Couldn't load this page. Check your internet connection.";

  // ---- Account status ----
  static const String accountDisabledTitle = 'Account disabled';
  static const String accountDisabledMessage = "Your access to this pharmacy has been turned off. Ask the owner, or sign out.";
  static const String waitingOwnerTitle = "Waiting for the pharmacy owner";
  static const String waitingOwnerMessage = "The pharmacy owner hasn't started a plan yet. You can start selling as soon as they do.";
  static const String signOut = 'Sign out';
  static const String signOutTitle = 'Sign out?';
  static const String signOutMessage = 'The current cart will be cleared. Sign in again with your email and password.';
  static const String account = 'Account';
  static const String roleOwner = 'Owner';
  static const String roleManager = 'Manager';
  static const String roleCashier = 'Cashier';
  static const String roleStaff = 'Staff';
  static const String noPermission = "You don't have permission to do this. Ask the pharmacy owner.";

  // ---- Subscription: trial, Play Billing, manual payments ----
  static const String freeTrialTitle = 'Try Pharmacy POS free';
  static const String monthFreeTrial = '-month free trial';
  static const String upTo = 'up to';
  static const String employeesLower = 'employees';
  static const String unlimitedEmployees = 'unlimited employees';
  static const String startFreeTrial = 'Start free trial';
  static const String trialStarted = 'Your free trial has started!';
  static const String errTrialUsed = "This pharmacy has already used its free trial.";
  static const String errTrialPhoneUsed = 'A free trial was already used with this phone number';
  static const String errTrialNeedsPhone = "Add your pharmacy phone number to start the free trial.";
  static const String restorePurchase = 'Restore purchase';
  static const String purchasePending = 'Payment pending — your plan activates as soon as Google Play confirms it.';
  static const String purchaseCancelled = 'Purchase cancelled';
  static const String purchaseFailed = 'Purchase failed. Please try again.';
  static const String purchaseSuccess = 'Thank you! Your plan is active.';
  static const String verifyingPurchase = 'Verifying your purchase…';
  static const String billingUnavailable = "Google Play billing isn't available on this device.";
  static const String productUnavailable = "This plan isn't available on Google Play yet.";
  static const String restoreStarted = 'Checking Google Play for previous purchases…';
  static const String managedByOwner = "Your subscription is managed by the pharmacy owner.";
  static const String approxPrefix = '≈';
  static const String perMonthShort = '/month';
  static const String continueWith = 'Continue with';
  static const String subPending = 'Payment pending';
  static const String subCancelled = 'Cancelled';
  static const String choosePlanHintPlay = 'Billed by Google Play. Cancel anytime from the Play Store.';
  static const String pendingPaymentHint = "We're checking your payment — your plan activates once it's approved.";
  static const String manualPayTitle = 'Pay with bKash / Nagad';
  static const String paymentMethod = 'Payment method';
  static const String sendMoneyTo = 'Send money to';
  static const String senderNumber = 'Your sender number';
  static const String trxId = 'Transaction ID (TrxID)';
  static const String submitPayment = 'Submit payment';
  static const String paymentSubmitted = "Payment submitted. We'll activate your plan after checking it.";
  static const String amountToPay = 'Amount to pay';

  // ---- Smart insights (on-device, no AI cost) ----
  static const String smartInsights = 'Smart insights';
  static const String smartInsightsMenuHint = "Reorder, expiry, forecast, dues, profit leaks";
  static const String smartInsightsFootnote =
      'Worked out on this phone from your last 8 weeks of sales. Nothing is changed or sent anywhere.';
  static const String insNeedsAttention = 'Needs attention';
  static const String insToReorder = 'To reorder';
  static const String insExpiring = 'Expiring';
  static const String insDueAtRisk = 'Due at risk';
  static const String showMore = 'Show more';
  static const String showLess = 'Show less';

  static const String insForecast = 'Sales forecast';
  static const String insTomorrow = 'Tomorrow';
  static const String insNext7 = 'Next 7 days';
  static const String insLast7 = 'Last 7 days';
  static const String insVsPrevWeek = 'vs the week before';
  static const String insForecastNeedsData = 'A forecast needs about 2 weeks of sales. Keep selling — it gets better every week.';

  static const String insReorder = 'Reorder soon';
  static const String insReorderHint = 'Running out within 7 days at the current speed';
  static const String insReorderNone = "No medicine runs out in the next week.";
  static const String insOrder = 'Order';
  static const String insPerDay = '/day';
  static const String insDaysLeft = 'days left';
  static const String insOutNow = 'Out of stock';

  static const String insExpiry = 'Expiring before it sells';
  static const String insExpiryHint = "Sell these first or return to the company before expiry";
  static const String insExpiryNone = "No medicine is expected to expire unsold.";
  static const String insExpiredOnShelf = 'Expired — remove from shelf';
  static const String insExpiresIn = 'Expires in';
  static const String insExpiresToday = 'Expires today';
  static const String insLikelyUnsold = 'likely unsold';
  static const String insTryDiscount = 'Try';
  static const String insOff = 'off';

  static const String insDueRisk = 'Dues to collect';
  static const String insDueRiskHint = 'Oldest and largest first';
  static const String insDueRiskNone = 'No customer owes you money.';
  static const String insRiskHigh = 'High risk';
  static const String insRiskMedium = 'Follow up';
  static const String insRiskLow = 'Recent';
  static const String insOldestDue = 'oldest unpaid';
  static const String insOver8Weeks = 'over 8 weeks';
  static const String insRemind = 'Remind';
  static const String insDaysAgo = 'days ago';

  static const String insLapsed = 'Customers who stopped coming';
  static const String insLapsedHint = 'Regulars who are well past their usual visit';
  static const String insLapsedNone = "All your regular patients are still coming.";
  static const String insUsuallyEvery = 'usually every';
  static const String insDays = 'days';
  static const String insLastVisit = 'Last visit';
  static const String insMissYou = 'we miss you! Come visit us again soon.';

  static const String insLeaks = 'Profit leaks (30 days)';
  static const String insLeaksHint = 'Where your profit went';
  static const String insItemProfit = 'Profit on items';
  static const String insDiscounts = 'Discounts given';
  static const String insBelowCost = 'Sold below cost';
  static const String insStockLoss = 'Damage & waste';
  static const String insExpenses = 'Expenses';
  static const String insNetProfit = 'Net profit';
  static const String insExpiredOnHand = 'Expired stock on shelf';
  static const String insDeadMoney = 'Money stuck in dead stock';
  static const String insOfProfit = 'of profit';

  static const String insMargins = 'Price check';
  static const String insMarginsHint = 'Selling at a loss or under 5% margin';
  static const String insMarginsNone = "Every medicine sells above its purchase price.";
  static const String insLoss = 'Loss';
  static const String insMargin = 'Margin';
  static const String insMissingCost = "medicines have no purchase price, so their profit is unknown.";

  static const String insSlow = 'Dead & slow stock';
  static const String insSlowHint = 'Money sitting on the shelf';
  static const String insSlowNone = "Every medicine on the shelf is selling.";
  static const String insNoSale30 = 'No sale in 30+ days';
  static const String insNotSoldYet = 'Not sold in 8 weeks';
  static const String insLastsAbout = 'Lasts about';

  static const String insPeaks = 'Busy hours';
  static const String insPeaksHint = "When your pharmacy sells the most";
  static const String insPeaksNone = 'Not enough sales yet.';
  static const String insBusiest = 'Busiest';
  static const String insBestDay = 'Best day';
  static const String insQuietDay = 'Quietest day';

  static const String insTogether = 'Often bought together';
  static const String insTogetherHint = "Medicines often prescribed together";
  static const String insTogetherNone = "No medicine pairs yet — they show up as sales grow.";
  static const String insOfTimes = 'of the time';
  static const String insWith = 'with';
  static const String insAlsoBuy = 'Customers also buy';

  static const String insUnusual = 'Unusual activity';
  static const String insUnusualHint = 'Worth a look — not proof of wrongdoing';
  static const String insUnusualNone = 'Nothing unusual found.';
  static const String insHighDiscount = 'Gives far more discount than the rest';
  static const String insBelowCostSales = 'Sold items below purchase price';
  static const String insLossSpike = 'Damage & waste jumped this week';
  static const String insUnknownStaff = 'Unknown staff';
  static const String insSales = 'sales';
  static const String insItems = 'items';
  static const String insRecords = 'records';
  static const String insTimesUsual = '× the usual';
  static const String insVoidNote = 'Voided invoices are deleted, so they cannot be checked here.';

  // ---- Subscription history ----
  static const String subscriptionHistory = 'Subscription history';
  static const String subscriptionHistoryHint = 'Trial, payments and renewals';

  // Buying while the current plan still has days left
  static const String renewEarlyTitle = 'Renew before it ends?';
  static const String changePlanTitle = 'Your plan is still running';
  static const String renewCurrentPlan = 'Current plan';
  static const String renewEndsOn = 'Ends on';
  static const String renewNewPlan = 'You are buying';
  static const String renewNewEnd = 'New end date';
  static String daysLeftCount(int n) => n == 1 ? '1 day left' : '$n days left';
  static String daysCount(int n) => n == 1 ? '1 day' : '$n days';
  static String renewDaysAdded(int left, int days) =>
      'You won\'t lose anything: the new $days days start after your current '
      'plan ends, so your ${daysLeftCount(left)} are kept.';
  static const String renewPendingWarning =
      'A payment you sent is still waiting for approval. Pay again only if you '
      'want to buy one more plan.';
  static const String noHistoryTitle = 'No history yet';
  static const String noHistoryMessage = 'Your free trial, payments and renewals will show here.';
  static const String histManual = 'Manual payment';
  static const String histPlay = 'Google Play';
  static const String histAdmin = 'By Pharmacy POS team';
  static const String histPlanSet = 'Plan set';
  static const String histExtended = 'Extended';
  static const String histRunning = 'Running';
  static const String histEnded = 'Ended';
  static const String histPending = 'Pending';
  static const String histApproved = 'Approved';
  static const String histRejected = 'Rejected';
  static const String histPaid = 'Paid';
  static const String histExpired = 'Expired';
  static const String histNotPaid = 'Not paid';
  static const String histRefunded = 'Refunded';
  static const String histPendingManual = 'Waiting for approval. The new plan starts once it is approved.';
  static const String histPendingPlay = 'Waiting for Google Play to confirm the payment. The plan starts once it is paid.';
  static const String histValidUntil = 'Valid until';
  static const String histStarted = 'Started';
  static const String histReviewed = 'Reviewed';
  static const String histTrx = 'TrxID';

  // ---- Subscription banners / read-only ----
  static const String trialEndsIn = 'Trial ends in';
  static const String planEndsIn = 'Plan ends in';
  static const String daysChoosePlan = 'days — choose a plan';
  static const String subExpiredBannerTitle = 'Subscription expired';
  static const String subExpiredBannerMessage = 'Your data is safe — renew to keep selling';
  static const String readOnlyTitle = 'Renew to continue';
  static const String readOnlyMessage = "Your subscription has expired, so the pharmacy is read-only. Your data is safe — renew to add sales, medicines, customers and expenses again.";
  static const String readOnlyStaffMessage = "The pharmacy's subscription has expired, so it's read-only for now. Ask the owner to renew.";
  static const String renewNow = 'Renew';

  // ---- Employees: accounts and limits ----
  static const String employeeLimitTitle = 'Employee limit reached';
  static const String planAllows = 'Your plan allows';
  static const String upgradeToAddMore = 'employees. Upgrade to add more.';
  static const String errEmployeeLimit = 'Your plan has reached its employee limit. Upgrade to add more.';
  static const String upgrade = 'Upgrade';
  static const String ofWord = 'of';
  static const String errSecondOwner = "A pharmacy has one owner. Pick another role.";
  static const String errRemoveOwner = "The pharmacy owner can't be removed.";
  static const String sendResetEmail = 'Send password reset email';
  static const String resetEmailSentTo = 'Password reset email sent to';
  static const String removeEmployeeTitle = 'Remove employee?';
  static const String removeEmployeeMessage = 'will no longer be able to sign in. Past sales keep their name.';
  static const String employeeRemoved = 'Employee removed';
  static const String remove = 'Remove';
  static const String emailLockedHint = "The sign-in email can't be changed here.";
  static const String passwordResetHint = 'Passwords are changed with a reset email sent to the employee.';
  static const String employeeAccountNote = 'The employee signs in on their own phone with this email and password.';
  static const String setupSupport = 'Setup help and support';

  // ---- Create account (no Firebase Auth) ----
  static const String forgotPasswordMessage = 'Hi Pharmacy POS team, I forgot my Pharmacy POS password. My email:';
  static const String whatsAppNumber = 'WhatsApp number';
  static const String createAccountSubtitle = 'Create your Pharmacy POS account';
  static const String errWhatsApp = 'Enter a valid WhatsApp number';

  // ---- Free trial: one per phone and per email ----
  static const String errTrialEmailUsed = 'A free trial was already used with this email address';
  static const String errTrialUsedAlready = 'A free trial was already used with this phone number or email address';
  static const String errTrialRejected =
      "Couldn't start the free trial — the server refused it. Please contact Pharmacy POS support.";

  // ---- Offline / sync ----
  static const String offline = 'Offline';
  static const String offlineSaved = 'Saved on this phone — syncs when you\'re back online';
  static const String syncing = 'Back online · syncing…';
  static const String synced = 'All changes synced';
  static const String errNeedsInternet = 'You\'re offline. This needs an internet connection — please try again when you\'re online.';
  static const String errOfflineSignIn =
      'You\'re offline. The first sign-in on this phone needs internet — connect and try again.';

  // ---- Payment methods (owner managed) ----
  static const String paymentBank = 'Bank transfer';
  static const String paymentOther = 'Other';
  static const String paymentMethodsMenuHint = 'Cash, card, bKash, Nagad… shown at checkout';
  static const String paymentMethodsInfo =
      'These are offered at checkout and when collecting dues. Old invoices keep the names they were paid with.';
  static const String newPaymentMethod = 'New payment method';
  static const String editPaymentMethod = 'Edit payment method';
  static const String methodName = 'Name';
  static const String methodNameHint = 'e.g. bKash, Nagad, City Bank card';
  static const String methodType = 'Type';
  static const String methodDetails = 'Account / wallet number (optional)';
  static const String methodDetailsHint = 'Shown to the cashier at checkout';
  static const String showAtCheckout = 'Show at checkout';
  static const String paymentMethodSaved = 'Payment method saved';
  static const String paymentMethodDeleted = 'Payment method deleted';
  static const String deletePaymentMethodTitle = 'Delete payment method?';
  static const String deletePaymentMethodMessage = 'It will no longer be offered. Past invoices are not changed.';
  static const String errLastPaymentMethod = 'Keep at least one payment method switched on.';
  static const String errMethodNameTaken = 'A payment method with this name already exists.';
  static const String addPaymentMethod = 'Add payment method';
  static const String hidden = 'Hidden';

  // ---- Checkout: split payment ----
  static const String splitPayment = 'Split payment';
  static const String addMethod = 'Add method';
  static const String payLater = 'Due';
  static const String advanceVia = 'Advance paid with';
  static const String restOfBill = 'Rest of the bill';
  static const String remaining = 'Remaining';
  static const String errOverpaidNonCash = 'Only cash can be more than the bill. Lower the card / mobile amount.';
  static const String paidWithLabel = 'Paid with';

  // ---- Hold sale ----
  static const String holdSale = 'Hold sale';
  static const String hold = 'Hold';
  static const String heldSales = 'Held sales';
  static const String holdLabel = 'Name (optional)';
  static const String holdLabelHint = "e.g. Rahim, Dr. Karim prescription";
  static const String holdHint = "Park this bill and serve the next customer. Stock is checked again when you resume.";
  static const String saleHeld = 'Sale put on hold';
  static const String resume = 'Resume';
  static const String noHeldSalesTitle = 'No sales on hold';
  static const String noHeldSalesMessage = "Hold a bill from checkout to serve another customer first.";
  static const String holdCurrentCart = 'Hold current cart';
  static const String replaceCartTitle = 'Hold the current cart?';
  static const String replaceCartMessage = "Your bill has medicines. They will be put on hold so you can open this sale.";
  static const String discardHeldTitle = 'Discard held sale?';
  static const String discardHeldMessage = 'This cart will be deleted. Stock is not affected.';
  static const String discard = 'Discard';
  static const String heldSaleDiscarded = 'Held sale discarded';
  static const String heldBy = 'Held by';
  static const String saleResumed = 'Sale resumed';
  static const String itemsDropped = 'item(s) removed — deleted or out of stock';
  static const String itemsReduced = 'item(s) lowered to the stock left';

  // ---- Damage & waste (stock losses) ----
  static const String damageWaste = 'Damage & waste';
  static const String damageWasteMenuHint = "Expired, damaged or lost medicines";
  static const String recordLoss = 'Record loss';
  static const String newStockLoss = 'Record damage / waste';
  static const String lossDamaged = 'Damaged';
  static const String lossExpired = 'Expired';
  static const String lossWaste = 'Waste / spoiled';
  static const String lossLost = 'Lost / stolen';
  static const String lossOther = 'Other';
  static const String countCorrection = 'Count correction';
  static const String reason = 'Reason';
  static const String lossValue = 'Loss value';
  static const String stockLoss = 'Stock loss';
  static const String topReason = 'Top reason';
  static const String selectProduct = "Select medicine";
  static const String searchTrackedProducts = "Search medicines with stock";
  static const String noStockToRemove = "No medicines with stock";
  static const String noStockToRemoveHint = "Only medicines that track stock and have some on hand can be written off.";
  static String searchToSeeMore(int n) => '$n more — type to narrow the list';
  static const String noLossesTitle = 'No damage or waste';
  static const String noLossesMessage = "Record expired or damaged medicines to see what it costs you.";
  static const String lossRecorded = 'Loss recorded · stock updated';
  static const String undoLossTitle = 'Undo this record?';
  static const String undoLossMessage = 'The stock goes back on the shelf and the record is deleted.';
  static const String undoLossProductGone = "The medicine was deleted, so only the record is removed.";
  static const String undo = 'Undo';
  static const String lossUndone = 'Record removed · stock restored';
  static const String errNoStockToRemove = "There is no stock of this medicine to remove.";
  static const String errMoreThanStock = 'More than the stock on hand';
  static const String lossAtCost = 'Valued at purchase price';
  static const String removeReasonHint = 'Damaged, expired, waste and lost are saved under Damage & waste.';

  // ---- Suppliers ----
  static const String suppliers = 'Suppliers';
  static const String supplier = 'Supplier';
  static const String suppliersMenuHint = "Companies, distributors, dues and advances";
  static const String newSupplier = 'New supplier';
  static const String addSupplier = 'Add supplier';
  static const String editSupplier = 'Edit supplier';
  static const String supplierAdded = 'Supplier added';
  static const String supplierDeleted = 'Supplier deleted';
  static const String supplierNotFound = 'Supplier not found';
  static const String deleteSupplierTitle = 'Delete supplier?';
  static const String deleteSupplierMessage = "The supplier and their payment history are removed. Medicines and stock are not changed.";
  static const String supplierNameHint = "Company rep / distributor name";
  static const String companyOptional = 'Company (optional)';
  static const String phoneOptional = 'Phone (optional)';
  static const String openingDueOptional = 'Previous due (optional)';
  static const String openingDueHint = 'What you already owe this supplier';
  static const String openingBalance = 'Opening balance';
  static const String searchSuppliersHint = 'Search name, company or phone';
  static const String noSuppliersTitle = 'No suppliers yet';
  static const String noSuppliersMessage = "Add pharma companies and distributors to track what you owe and what you paid.";
  static const String withAdvance = 'With advance';
  static const String advance = 'Advance';
  static const String purchased = 'Purchased';
  static const String supplierPurchase = 'Purchase';
  static const String supplierPayment = 'Payment';
  static const String supplierAdvance = 'Advance';
  static const String addPurchase = 'Add purchase / bill';
  static const String paySupplier = 'Pay supplier';
  static const String giveAdvance = 'Give advance';
  static const String pay = 'Pay';
  static const String bill = 'Bill';
  static const String billTotal = 'Bill total';
  static const String paidNow = 'Paid now';
  static const String transactions = 'Transactions';
  static const String noTransactionsYet = 'No purchases or payments yet';
  static const String settled = 'Settled';
  static const String youOwe = 'You owe';
  static const String advanceWithSupplier = 'Advance with supplier';
  static const String nothingOwed = 'Nothing owed';
  static const String entrySaved = 'Saved';
  static const String deleteEntryTitle = 'Delete this entry?';
  static const String deleteEntryMessage =
      'The supplier balance is reversed. Stock added with this purchase is not changed.';
  static const String entryDeleted = 'Entry deleted';
  static const String extraBecomesAdvance = 'kept as advance';
  static const String addedToDue = 'added to due';
  static const String takenFromAdvance = 'taken from advance';
  static const String errPaidMoreThanBill = 'More than the bill';
  static const String supplierOptional = 'Supplier (optional)';
  static const String selectSupplier = 'Select supplier';
  static const String tapToSelectSupplier = 'Tap to choose who you bought it from';
  static const String supplierPurchaseHint = 'Leave the bill empty to use quantity × cost price.';
  static const String defaultSupplierHint = "Shown when you restock this medicine.";
  static const String lastSupplier = 'Usual supplier';

  // ---- Pharmacy ----
  static const String medicineDetails = 'Medicine details';
  static const String genericName = 'Generic name';
  static const String genericNameHint = 'e.g. Paracetamol';
  static const String strength = 'Strength';
  static const String strengthHint = 'e.g. 500 mg, 5 mg/5 ml';
  static const String manufacturer = 'Company / manufacturer';
  static const String manufacturerHint = 'e.g. Beximco Pharmaceuticals Ltd.';
  static const String rackLocation = 'Rack / shelf (optional)';
  static const String rackLocationHint = 'e.g. A-3, Fridge, Counter';
  static const String rack = 'Rack';
  static const String prescriptionRequired = 'Prescription required (Rx)';
  static const String prescriptionRequiredHint = 'Antibiotics, controlled and other Rx-only medicines';
  static const String rxShort = 'Rx';
  static const String rxOnly = 'Prescription only';
  static const String rxInCartTitle = 'Prescription medicines in this bill';
  static const String rxInCartMessage = 'Check the patient\'s prescription before selling:';
  static const String rxChecked = 'Prescription checked';
  static const String mrp = 'MRP';
  static const String sellingPriceMrp = 'Selling price (MRP)';
  static const String perUnit = 'per';
  static const String pack = 'Pack';
  static const String medicineDatabase = 'Medicine database';
  static const String pickFromDatabase = 'Pick from medicine database';
  static const String pickFromDatabaseHint = '21,000+ medicines — brand, generic, company and MRP filled in for you';
  static const String searchDatabaseHint = 'Type brand or generic, e.g. napa, omeprazole';
  static const String databaseLoading = 'Loading medicine database…';
  static const String databaseStartTyping = 'Start typing a brand name, generic name or company.';
  static const String databaseNoResult = 'Not in the database — type the details yourself.';
  static const String filledFromDatabase = 'Filled from the medicine database — check price and stock';
  static const String sameGeneric = 'Same generic';
  static const String alternatives = 'Alternatives (same generic)';
  static const String noAlternatives = 'No other brand of this generic in stock';
  static const String drugLicense = 'Drug licence no. (optional)';
  static const String drugLicenseHint = 'e.g. DL-12345';
  static const String drugLicenseShort = 'D.L. No';
  static const String pharmacist = 'Pharmacist';
  static const String pharmacistName = 'Pharmacist (optional)';
  static const String pharmacistNameHint = 'Registered pharmacist name';
  static const String expiryAlerts = 'Expiry alerts';
  static const String expiredMedicines = 'expired';
  static const String expiringIn90 = 'expiring in 90 days';
  static const String noExpiryAlerts = 'No medicine is expired or expiring soon';
  static const String currentBill = 'Current bill';
  static const String rxFilter = 'Rx only';
}
