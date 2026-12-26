import 'package:flutter/material.dart';

const _bg = Color(0xFFEFF9FC), _teal = Color(0xFF159AB0), _deep = Color(0xFF18536A), _muted = Color(0xFF587987), _line = Color(0xFFD5EAF0);

class CustomerCompleteLedgerScreen extends StatefulWidget {
  const CustomerCompleteLedgerScreen({super.key});
  @override
  State<CustomerCompleteLedgerScreen> createState() => _CustomerCompleteLedgerScreenState();
}

class _CustomerCompleteLedgerScreenState extends State<CustomerCompleteLedgerScreen> {
  final _search = TextEditingController();
  String _filter = 'All Customers', _page = 'Directory', _customer = 'Ali Ahmad Shah', _openingType = 'Udhaar', _category = 'Regular';
  final _newName = TextEditingController(), _newMobile = TextEditingController(), _newWhatsapp = TextEditingController(), _newEmail = TextEditingController(), _newAddress = TextEditingController(), _newAmount = TextEditingController(), _newNotes = TextEditingController();
  final _product = TextEditingController(), _qty = TextEditingController(text:'1'), _rate = TextEditingController(text:'180');
  final List<Map<String, dynamic>> _added = [];
  @override
  void dispose(){_search.dispose();_product.dispose();_qty.dispose();_rate.dispose();_newName.dispose();_newMobile.dispose();_newWhatsapp.dispose();_newEmail.dispose();_newAddress.dispose();_newAmount.dispose();_newNotes.dispose();super.dispose();}
  void _open(String p)=>setState(()=>_page=p);
  @override
  Widget build(BuildContext context){
    final title={'Directory':'Customers Easy Ledger','Add Customer':'Add New Customer','Manual Entry':'Manual Entry','Customer Detail':'Customer Detail','Purchase History':'Complete Purchase History','Recovery History':'Recovery History','Sales Return History':'Sales Return History','Minute-by-Minute Ledger':'Minute-by-Minute Ledger','Reports':'Customer Reports'}[_page]!;
    return Scaffold(backgroundColor:_bg,appBar:AppBar(backgroundColor:Colors.white,foregroundColor:_deep,elevation:0,leading:_page=='Directory'?null:IconButton(icon:const Icon(Icons.arrow_back),onPressed:()=>_open('Directory')),title:Text(title,style:const TextStyle(fontSize:16,fontWeight:FontWeight.bold))),body:_page=='Directory'?_directory():_page=='Add Customer'?_addCustomer():_page=='Manual Entry'?_manual():_page=='Customer Detail'?_detail():_page=='Purchase History'?_history(0):_page=='Recovery History'?_history(1):_page=='Sales Return History'?_history(2):_page=='Minute-by-Minute Ledger'?_timeline():_reports());
  }
  Widget _directory(){
    final data=[['Ali Ahmad Shah','CUS-001','0300-1234567','2990','1000','1990','Partial'],['Ahmed Khan','CUS-002','0312-1234567','5000','0','5000','Unpaid'],['Bilal Ahmed','CUS-003','0333-1234567','8000','8000','0','Paid'],['Hassan Ali','CUS-004','0345-1234567','4000','5000','-1000','Advance']];
    final rows=data.where((r){
      final queryMatch=(r[0]+r[1]+r[2]).toLowerCase().contains(_search.text.toLowerCase());
      final remaining=double.tryParse(r[5])??0;
      bool categoryMatch=true;
      if(_filter=='Udhaar Wale'||_filter=='Highest Balance') categoryMatch=remaining>0;
      if(_filter=='Clear Balance') categoryMatch=remaining<=0;
      if(_filter=='Overdue Customers') categoryMatch=r[6]=='Unpaid'||r[6]=='Partial';
      return queryMatch&&categoryMatch;
    }).toList();
    if(_filter=='Highest Balance'){
      rows.sort((a,b)=>(double.tryParse(b[5])??0).compareTo(double.tryParse(a[5])??0));
    }
    return ListView(padding:const EdgeInsets.all(14),children:[
      const Text('Complete Customer Financial Records',style:TextStyle(color:_muted,fontSize:12)),const SizedBox(height:12),
      _hero('TOTAL OUTSTANDING UDHAAR','Rs. 33,000','125 registered customers'),
      const SizedBox(height:12),const Text('Financial Overview',style:TextStyle(color:_deep,fontWeight:FontWeight.bold)),
      Row(children:[Expanded(child:_metric('Total Customers','125')),const SizedBox(width:7),Expanded(child:_metric('Total Udhaar','Rs.85,000'))]),
      const SizedBox(height:7),Row(children:[Expanded(child:_metric('Jama Raqam','Rs.52,000')),const SizedBox(width:7),Expanded(child:_metric('Remaining','Rs.33,000'))]),
      const SizedBox(height:12),
      _card(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        const Text('Payment Status',style:TextStyle(color:_deep,fontWeight:FontWeight.bold,fontSize:13)),
        const SizedBox(height:9),
        ClipRRect(borderRadius:BorderRadius.circular(8),child:Row(children:[
          Expanded(flex:18,child:Container(height:9,color:const Color(0xFFE18A3C))),
          Expanded(flex:25,child:Container(height:9,color:const Color(0xFF4388CE))),
          Expanded(flex:72,child:Container(height:9,color:const Color(0xFF229B68))),
          Expanded(flex:10,child:Container(height:9,color:const Color(0xFF8968C9))),
        ])),
        const SizedBox(height:10),
        Wrap(spacing:14,runSpacing:7,children:[
          _statusCount('18','Unpaid',const Color(0xFFE18A3C)),
          _statusCount('25','Partial',const Color(0xFF4388CE)),
          _statusCount('72','Paid',const Color(0xFF229B68)),
          _statusCount('10','Advance',const Color(0xFF8968C9)),
        ]),
      ])),
      const SizedBox(height:12),Row(children:[const Expanded(child:Text('Customer Directory',style:TextStyle(color:_deep,fontWeight:FontWeight.bold,fontSize:15))),ElevatedButton.icon(onPressed:()=>_open('Add Customer'),icon:const Icon(Icons.person_add_alt_1,size:17),label:const Text('Add Customer'),style:ElevatedButton.styleFrom(backgroundColor:_teal,foregroundColor:Colors.white,visualDensity:VisualDensity.compact,padding:const EdgeInsets.symmetric(horizontal:11,vertical:9),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(10))))]),const SizedBox(height:7),
      TextField(controller:_search,onChanged:(_)=>setState((){}),decoration:_input('Search name, mobile, CNIC or ID',Icons.search)),
      GridView.count(shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),crossAxisCount:3,mainAxisSpacing:7,crossAxisSpacing:7,childAspectRatio:1.23,children:[
        _categoryTile('All Customers',Icons.groups_rounded,()=>setState(()=>_filter='All Customers'),_filter=='All Customers'),
        _categoryTile('Udhaar Wale',Icons.account_balance_wallet_rounded,()=>setState(()=>_filter='Udhaar Wale'),_filter=='Udhaar Wale'),
        _categoryTile('Clear Balance',Icons.verified_rounded,()=>setState(()=>_filter='Clear Balance'),_filter=='Clear Balance'),
        _categoryTile('Highest Balance',Icons.trending_up_rounded,()=>setState(()=>_filter='Highest Balance'),_filter=='Highest Balance'),
        _categoryTile('Overdue Customers',Icons.warning_amber_rounded,()=>setState(()=>_filter='Overdue Customers'),_filter=='Overdue Customers'),
        _categoryTile('Balance History',Icons.history_rounded,()=>_open('Minute-by-Minute Ledger'),false),
      ]),
      const SizedBox(height:9),
      ...rows.map((r)=>Padding(padding:const EdgeInsets.only(bottom:8),child:InkWell(onTap:(){_customer=r[0];_open('Customer Detail');},child:_card(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Row(children:[const Icon(Icons.account_circle,color:_teal,size:30),const SizedBox(width:8),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(r[0],style:const TextStyle(color:_deep,fontWeight:FontWeight.bold,fontSize:13)),Text(r[1]+' • '+r[2],style:const TextStyle(color:_muted,fontSize:10))])),_pill(r[6])]),
        const SizedBox(height:10),Row(children:[_amount('Udhaar',r[3]),_amount('Received',r[4]),_amount('Remaining',r[5])]),const Align(alignment:Alignment.centerRight,child:Text('Open Complete Ledger  →',style:TextStyle(color:_teal,fontSize:10,fontWeight:FontWeight.bold)))
      ]))))),
      const Text('Demo records only. Live database is not connected in this preview.',style:TextStyle(color:_muted,fontSize:10,fontStyle:FontStyle.italic))
    ]);
  }
  Widget _addCustomer()=>Form(child:ListView(padding:const EdgeInsets.all(14),children:[
    _hero('NEW CUSTOMER ACCOUNT','Add Customer','Create a customer profile and opening khata'),
    _sectionTitle('Customer Information',Icons.person_outline),
    _formField('Customer Full Name *',_newName,'Enter customer full name',Icons.person),
    _formField('Mobile Number *',_newMobile,'03XX-XXXXXXX',Icons.phone,keyboard:TextInputType.phone),
    _formField('WhatsApp Number',_newWhatsapp,'Enter WhatsApp number',Icons.chat,keyboard:TextInputType.phone),
    _formField('Email Address',_newEmail,'Enter email address',Icons.email,keyboard:TextInputType.emailAddress),
    _formField('Customer Address',_newAddress,'Enter complete address',Icons.location_on,maxLines:2),
    const SizedBox(height:5),
    _sectionTitle('Account Information',Icons.account_balance_wallet_outlined),
    _card(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const Text('Customer ID',style:TextStyle(color:_muted,fontSize:10)),
      const SizedBox(height:5),
      Row(children:[const Icon(Icons.tag,color:_teal),const SizedBox(width:8),const Expanded(child:Text('Auto Generated on Save',style:TextStyle(color:_deep,fontWeight:FontWeight.bold,fontSize:12))),_pill('AUTO')],
      ),
    ])),
    _card(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const Text('Opening Balance Type',style:TextStyle(color:_deep,fontWeight:FontWeight.bold,fontSize:12)),
      RadioListTile<String>(dense:true,contentPadding:EdgeInsets.zero,activeColor:_teal,title:const Text('Udhaar (Amount Receivable)',style:TextStyle(fontSize:11,color:_deep)),value:'Udhaar',groupValue:_openingType,onChanged:(v)=>setState(()=>_openingType=v!)),
      RadioListTile<String>(dense:true,contentPadding:EdgeInsets.zero,activeColor:_teal,title:const Text('Advance (Amount Payable)',style:TextStyle(fontSize:11,color:_deep)),value:'Advance',groupValue:_openingType,onChanged:(v)=>setState(()=>_openingType=v!)),
      RadioListTile<String>(dense:true,contentPadding:EdgeInsets.zero,activeColor:_teal,title:const Text('Zero Balance',style:TextStyle(fontSize:11,color:_deep)),value:'Zero Balance',groupValue:_openingType,onChanged:(v)=>setState(()=>_openingType=v!)),
    ])),
    if(_openingType!='Zero Balance')_formField('Opening Balance Amount',_newAmount,'Enter amount in Rs.',Icons.currency_rupee,keyboard:TextInputType.number),
    _card(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const Text('Opening Balance Date',style:TextStyle(color:_deep,fontWeight:FontWeight.bold,fontSize:12)),
      const SizedBox(height:6),
      const Text('Select date when customer account starts',style:TextStyle(color:_muted,fontSize:10)),
      const SizedBox(height:4),
      OutlinedButton.icon(onPressed:()=>_msg('Date picker will be connected in the implementation step.'),icon:const Icon(Icons.calendar_month),label:const Text('Select Opening Date'),style:OutlinedButton.styleFrom(foregroundColor:_teal,side:const BorderSide(color:_line))),
    ])),
    const SizedBox(height:5),
    _sectionTitle('Additional Details',Icons.notes),
    _card(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const Text('Customer Category',style:TextStyle(color:_deep,fontWeight:FontWeight.bold,fontSize:12)),
      const SizedBox(height:7),
      Wrap(spacing:6,children:['Regular','Wholesale','Retail'].map((v)=>ChoiceChip(label:Text(v),selected:_category==v,onSelected:(_)=>setState(()=>_category=v),selectedColor:const Color(0xFFDDF5F1),labelStyle:TextStyle(color:_category==v?_teal:_muted,fontSize:11),showCheckmark:false)).toList()),
    ])),
    _formField('Notes',_newNotes,'Additional customer details...',Icons.edit_note,maxLines:3),
    const SizedBox(height:8),
    ElevatedButton.icon(onPressed:(){
      if(_newName.text.trim().isEmpty||_newMobile.text.trim().isEmpty){_msg('Customer name aur mobile number zaroori hain.');return;}
      _msg('Form design ready. Customer save aur database integration abhi pending hai.');
    },icon:const Icon(Icons.person_add_alt_1),label:const Text('SAVE CUSTOMER'),style:ElevatedButton.styleFrom(backgroundColor:_teal,foregroundColor:Colors.white,minimumSize:const Size.fromHeight(50),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(13)))),
    const SizedBox(height:5),
    const Text('Design approved. Saving to the live customer database will be connected separately.',textAlign:TextAlign.center,style:TextStyle(color:_muted,fontSize:10,fontStyle:FontStyle.italic)),
  ]));
  Widget _sectionTitle(String title,IconData icon)=>Padding(padding:const EdgeInsets.only(top:10,bottom:3),child:Row(children:[Icon(icon,color:_teal,size:19),const SizedBox(width:7),Text(title,style:const TextStyle(color:_deep,fontWeight:FontWeight.bold,fontSize:14))]));
  Widget _formField(String label,TextEditingController controller,String hint,IconData icon,{TextInputType keyboard=TextInputType.text,int maxLines=1})=>Padding(padding:const EdgeInsets.only(top:8),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(label,style:const TextStyle(color:_deep,fontWeight:FontWeight.w600,fontSize:11)),const SizedBox(height:5),TextField(controller:controller,keyboardType:keyboard,maxLines:maxLines,decoration:_input(hint,icon))]));
  Widget _detail()=>ListView(padding:const EdgeInsets.all(14),children:[
    _hero(_customer.toUpperCase(),'CUS-001 • 0300-1234567','Ali General Store • Gulshan-e-Iqbal, Karachi'),
    _section('Complete Personal Information',['Customer Name|'+_customer,'Customer ID|CUS-001','Mobile / WhatsApp|0300-1234567','Email|ali@example.com','CNIC|42101-1234567-1','Address|Gulshan-e-Iqbal, Karachi','Business / Shop|Ali General Store','Registration Date|15 Dec 2026']),
    _section('Financial Summary',['Total Purchases / Udhaar|Rs. 2,990','Payments Received|Rs. 1,000','Total Returns|Rs. 0','Remaining Balance|Rs. 1,990','Payment Status|Partial']),
    _nav('Complete Purchase History',Icons.shopping_bag,()=>_open('Purchase History')),_nav('Recovery / Payment History',Icons.payments,()=>_open('Recovery History')),_nav('Sales Return History',Icons.assignment_return,()=>_open('Sales Return History')),_nav('Minute-by-Minute Ledger',Icons.timeline,()=>_open('Minute-by-Minute Ledger')),_nav('PDF / Excel / Print Reports',Icons.file_present,()=>_open('Reports')),
    const Text('Sample customer profile; edit and save are not connected in preview.',style:TextStyle(color:_muted,fontSize:10,fontStyle:FontStyle.italic))
  ]);
  Widget _manual()=>ListView(padding:const EdgeInsets.all(14),children:[
    const Text('Customer Search',style:TextStyle(color:_deep,fontWeight:FontWeight.bold,fontSize:14)),
    const SizedBox(height:7),
    TextField(decoration:_input('Search customer name / mobile / ID',Icons.search),onChanged:(_)=>setState((){})),
    const SizedBox(height:8),
    _card(Row(children:[
      const CircleAvatar(backgroundColor:Color(0xFFDDF5F1),child:Icon(Icons.person,color:_teal)),
      const SizedBox(width:10),
      Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(_customer,style:const TextStyle(color:_deep,fontWeight:FontWeight.bold,fontSize:13)),
        const Text('CUS-001 • 0300-1234567',style:TextStyle(color:_muted,fontSize:10)),
      ])),
      _pill('Selected'),
    ])),
    const SizedBox(height:14),
    const Text('Product Database',style:TextStyle(color:_deep,fontWeight:FontWeight.bold,fontSize:14)),
    const SizedBox(height:7),
    TextField(controller:_product,onChanged:(_)=>setState((){}),decoration:_input('Search product name / SKU',Icons.search)),
    const SizedBox(height:8),
    _section('Selected Product Details',[
      'Product|'+(_product.text.isEmpty?'Sugar (sample product)':_product.text),
      'SKU|PRD-001',
      'Category|Grocery',
      'Unit|Kg',
      'Available Stock|120 Kg',
    ]),
    const SizedBox(height:9),
    Row(children:[
      Expanded(child:TextField(controller:_qty,keyboardType:TextInputType.number,onChanged:(_)=>setState((){}),decoration:_input('Quantity',Icons.numbers))),
      const SizedBox(width:8),
      Expanded(child:TextField(controller:_rate,keyboardType:TextInputType.number,onChanged:(_)=>setState((){}),decoration:_input('Sale Price',Icons.price_change))),
    ]),
    const SizedBox(height:9),
    _metric('Product Line Total','Rs. '+((_number(_qty.text))*(_number(_rate.text))).toStringAsFixed(0)),
    const SizedBox(height:5),
    ElevatedButton(onPressed:(){
      final q=_number(_qty.text),r=_number(_rate.text);
      if(q<=0||r<0){_msg('Quantity aur sale price check karein.');return;}
      setState(()=>_added.add({'name':_product.text.isEmpty?'Sugar':_product.text,'qty':q,'rate':r}));
    },style:ElevatedButton.styleFrom(backgroundColor:_teal,foregroundColor:Colors.white,minimumSize:const Size.fromHeight(45)),child:const Text('Add This Product',style:TextStyle(fontWeight:FontWeight.bold))),
    const SizedBox(height:14),
    const Text('Added Products',style:TextStyle(color:_deep,fontWeight:FontWeight.bold,fontSize:14)),
    const SizedBox(height:7),
    if(_added.isEmpty)_card(const Text('No products added yet',style:TextStyle(color:_muted,fontSize:11)))
    else ..._added.asMap().entries.map((entry){
      final index=entry.key,item=entry.value;
      final line=(item['qty'] as double)*(item['rate'] as double);
      return _card(Row(children:[
        const Icon(Icons.inventory_2_outlined,color:_teal,size:22),
        const SizedBox(width:8),
        Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(item['name'].toString(),style:const TextStyle(color:_deep,fontWeight:FontWeight.bold,fontSize:12)),
          Text('Qty '+(item['qty'] as double).toStringAsFixed(0)+' × Rs. '+(item['rate'] as double).toStringAsFixed(0),style:const TextStyle(color:_muted,fontSize:10)),
        ])),
        Text('Rs. '+line.toStringAsFixed(0),style:const TextStyle(color:_deep,fontWeight:FontWeight.bold,fontSize:11)),
        IconButton(tooltip:'Delete product',onPressed:()=>setState(()=>_added.removeAt(index)),icon:const Icon(Icons.delete_outline,color:Color(0xFFD36C91),size:19)),
      ]));
    }),
    const SizedBox(height:8),
    _hero('GRAND TOTAL','Rs. '+_added.fold<double>(0,(sum,item)=>sum+(item['qty'] as double)*(item['rate'] as double)).toStringAsFixed(0),_added.length.toString()+' products added'),
    ElevatedButton(onPressed:()=>_msg('Preview only — no database record saved.'),style:ElevatedButton.styleFrom(backgroundColor:_teal,foregroundColor:Colors.white,minimumSize:const Size.fromHeight(46)),child:const Text('Save Manual Entry',style:TextStyle(fontWeight:FontWeight.bold))),
    const Text('Design preview only. Live product database, stock deduction and customer balance posting are not connected yet.',style:TextStyle(color:_muted,fontSize:10,fontStyle:FontStyle.italic))
  ]);
  double _number(String value)=>double.tryParse(value.trim())??0;
  Widget _history(int type){
    final purchase=type==0,recovery=type==1;
    return ListView(padding:const EdgeInsets.all(14),children:[
      _hero(purchase?'TOTAL PURCHASES':recovery?'TOTAL RECOVERY':'TOTAL SALES RETURNS',purchase?'Rs. 2,990':recovery?'Rs. 1,000':'Rs. 0',_customer+' • CUS-001'),
      TextField(decoration:_input(purchase?'Search invoice / product':recovery?'Search receipt / reference':'Search return ID / invoice / product',Icons.search)),
      Wrap(spacing:5,children:(purchase?['All','Unpaid','Partial','Paid']:recovery?['All','Today','This Month','Custom Date']:['All','Pending','Approved','Refunded','Rejected']).map(_pill).toList()),
      if(purchase)...[
        _invoice('OB-000125','26 Dec 2026 • 10:15 AM',['Sugar|2 kg × Rs.180|Rs.360','Rice|3 kg × Rs.250|Rs.750','Cooking Oil|2 × Rs.500|Rs.1,000'],'Rs. 2,110'),
        _invoice('OB-000128','26 Dec 2026 • 11:30 AM',['Cooking Oil|1 × Rs.250|Rs.250','Soap|2 × Rs.150|Rs.300','Tea|1 × Rs.330|Rs.330'],'Rs. 880')
      ]else if(recovery)_section('REC-000001 • 26 Dec 2026 5:45 PM',['Customer|'+_customer,'Payment Method|Cash','Amount Received|Rs. 1,000','Balance Before|Rs. 2,990','Balance After|Rs. 1,990','Reference|REC-000001'])
      else _section('Sales Return History',['Return Records|No live returns in preview','Example Return ID|RET-000001','Original Invoice|OB-000125','Example Item|Sugar • 1 kg • Rs.180','Refund|Cash • Rs.180 • illustrative only']),
      Text(purchase?'Invoice payments shown as zero; recovery remains separate.':recovery?'Recovery is not allocated to a specific invoice.':'Return example is illustrative, not a live record.',style:const TextStyle(color:_muted,fontSize:10,fontStyle:FontStyle.italic))
    ]);
  }
  Widget _invoice(String id,String date,List<String> items,String total)=>_card(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Text(id,style:const TextStyle(color:_deep,fontWeight:FontWeight.bold)),Text(date,style:const TextStyle(color:_muted,fontSize:10)),
    const Divider(color:_line),Text(_customer,style:const TextStyle(color:_deep,fontWeight:FontWeight.bold,fontSize:12)),const Text('CUS-001 • 0300-1234567',style:TextStyle(color:_muted,fontSize:10)),
    ...items.map((s)=>_row(s)),const Divider(color:_line),_row('Invoice Total|'+total),_row('Invoice Paid|Rs. 0'),_row('Outstanding|'+total),
    Align(alignment:Alignment.centerRight,child:TextButton(onPressed:()=>_msg('Sample invoice preview.'),child:const Text('View Full Invoice')))
  ]));
  Widget _timeline()=>ListView(padding:const EdgeInsets.all(14),children:[
    _hero(_customer.toUpperCase(),'Rs. 1,990','CUS-001 • 0300-1234567 • Current Outstanding'),
    Row(children:[Expanded(child:_metric('Total Debit','Rs. 2,990')),const SizedBox(width:7),Expanded(child:_metric('Total Credit','Rs. 1,000'))]),
    _event('PURCHASE','26 Dec 2026 • 10:15 AM','OB-000125','+ Rs. 2,110','Rs. 2,110',false),
    _event('PURCHASE','26 Dec 2026 • 11:30 AM','OB-000128','+ Rs. 880','Rs. 2,990',false),
    _event('RECOVERY','26 Dec 2026 • 5:45 PM','REC-000001','− Rs. 1,000','Rs. 1,990',true),
    const Text('Chronological sample timeline. Recovery is not allocated to an individual invoice.',style:TextStyle(color:_muted,fontSize:10,fontStyle:FontStyle.italic))
  ]);
  Widget _event(String title,String date,String ref,String amount,String balance,bool credit)=>_card(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Row(children:[Expanded(child:Text(title,style:const TextStyle(color:_deep,fontWeight:FontWeight.bold))),_pill(credit?'CREDIT':'DEBIT')]),
    Text(date,style:const TextStyle(color:_muted,fontSize:10)),Text(ref,style:const TextStyle(color:_muted,fontSize:11)),
    Text(amount,style:TextStyle(color:credit?const Color(0xFF229B68):const Color(0xFFE18A3C),fontWeight:FontWeight.bold,fontSize:18)),
    const Divider(color:_line),_row('Running Balance|'+balance)
  ]));
  Widget _reports()=>ListView(padding:const EdgeInsets.all(14),children:[
    _hero('CUSTOMER STATEMENT',_customer,'Complete financial statement preview'),
    _section('Statement Summary',['Total Purchases|Rs. 2,990','Total Recovery|Rs. 1,000','Total Returns|Rs. 0','Closing Balance|Rs. 1,990']),
    _nav('PDF Customer Statement',Icons.picture_as_pdf,()=>_msg('PDF export will be connected during full integration.')),
    _nav('Excel Customer Report',Icons.table_chart,()=>_msg('Excel export will be connected during full integration.')),
    _nav('Print Customer Statement',Icons.print,()=>_msg('Print will be connected during full integration.')),
    const Text('Report actions are visual placeholders in this preview build.',style:TextStyle(color:_muted,fontSize:10,fontStyle:FontStyle.italic))
  ]);
  void _msg(String s)=>ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(s)));
  Widget _hero(String label,String value,String sub)=>Container(margin:const EdgeInsets.only(bottom:12,top:3),padding:const EdgeInsets.all(18),decoration:BoxDecoration(gradient:const LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[Color(0xFF28B4C8),_teal,Color(0xFF10677F)]),borderRadius:BorderRadius.circular(20),border:Border.all(color:const Color(0xFF8ADCE5),width:1),boxShadow:const[BoxShadow(color:Color(0x3318536A),blurRadius:16,offset:Offset(0,8)),BoxShadow(color:Colors.white,blurRadius:2,offset:Offset(-2,-2))]),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(label,style:const TextStyle(color:Colors.white70,fontSize:10,fontWeight:FontWeight.bold,letterSpacing:.7)),const SizedBox(height:7),Text(value,style:const TextStyle(color:Colors.white,fontSize:25,fontWeight:FontWeight.w900,shadows:[Shadow(color:Color(0x5518536A),blurRadius:5,offset:Offset(0,2))])),Text(sub,style:const TextStyle(color:Colors.white70,fontSize:10))]));
  Widget _categoryTile(String label,IconData icon,VoidCallback onTap,bool selected)=>InkWell(
    onTap:onTap,borderRadius:BorderRadius.circular(15),
    child:Container(
      padding:const EdgeInsets.symmetric(horizontal:5,vertical:9),
      decoration:BoxDecoration(
        gradient:LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:selected?[const Color(0xFFDDF5F7),const Color(0xFFBCE8EE)]:[Colors.white,const Color(0xFFF0FAFC)]),
        borderRadius:BorderRadius.circular(15),
        border:Border.all(color:selected?_teal:_line,width:selected?1.4:1),
        boxShadow:const[BoxShadow(color:Color(0x2418536A),blurRadius:9,offset:Offset(0,5)),BoxShadow(color:Colors.white,blurRadius:2,offset:Offset(-2,-2))],
      ),
      child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[
        Container(padding:const EdgeInsets.all(7),decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFFE5F8FA),Color(0xFFB9E7ED)]),borderRadius:BorderRadius.circular(10),boxShadow:const[BoxShadow(color:Color(0x3318536A),blurRadius:5,offset:Offset(0,3))]),child:Icon(icon,color:_teal,size:20)),
        const SizedBox(height:6),
        Text(label,textAlign:TextAlign.center,maxLines:2,style:TextStyle(color:_deep,fontSize:9,fontWeight:selected?FontWeight.w900:FontWeight.bold)),
      ]),
    ),
  );
  Widget _statusCount(String count,String label,Color color)=>Row(mainAxisSize:MainAxisSize.min,children:[Container(width:8,height:8,decoration:BoxDecoration(color:color,shape:BoxShape.circle)),const SizedBox(width:5),Text(count,style:TextStyle(color:color,fontWeight:FontWeight.bold,fontSize:11)),const SizedBox(width:3),Text(label,style:const TextStyle(color:_muted,fontSize:10))]);
  Widget _metric(String a,String b)=>Container(margin:const EdgeInsets.only(top:8,bottom:8),padding:const EdgeInsets.all(13),decoration:_box(),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Container(padding:const EdgeInsets.all(7),decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFFE5F8FA),Color(0xFFCDEEF2)]),borderRadius:BorderRadius.circular(10),boxShadow:const[BoxShadow(color:Color(0x2218536A),blurRadius:5,offset:Offset(0,3))]),child:const Icon(Icons.insights_rounded,color:_teal,size:19)),const SizedBox(height:8),Text(a,style:const TextStyle(color:_muted,fontSize:10)),Text(b,style:const TextStyle(color:_deep,fontSize:14,fontWeight:FontWeight.w900))]));
  Widget _amount(String a,String b)=>Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(a,style:const TextStyle(color:_muted,fontSize:9)),Text('Rs. '+b,style:const TextStyle(color:_deep,fontSize:10,fontWeight:FontWeight.bold))]));
  Widget _pill(String s)=>Chip(label:Text(s,style:const TextStyle(color:_teal,fontSize:9)),backgroundColor:const Color(0xFFDDF5F1),side:BorderSide.none,visualDensity:VisualDensity.compact);
  Widget _quick(String s,IconData i,VoidCallback f)=>InkWell(onTap:f,borderRadius:BorderRadius.circular(15),child:Container(margin:const EdgeInsets.all(4),decoration:BoxDecoration(gradient:const LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[Colors.white,Color(0xFFEAF7FA)]),borderRadius:BorderRadius.circular(15),border:Border.all(color:_line),boxShadow:const[BoxShadow(color:Color(0x2218536A),blurRadius:9,offset:Offset(0,5)),BoxShadow(color:Colors.white,blurRadius:2,offset:Offset(-2,-2))]),padding:const EdgeInsets.all(7),child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[Container(padding:const EdgeInsets.all(8),decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFFDDF5F7),Color(0xFFB9E7ED)]),borderRadius:BorderRadius.circular(11),boxShadow:const[BoxShadow(color:Color(0x3318536A),blurRadius:5,offset:Offset(0,3))]),child:Icon(i,color:_teal,size:21)),const SizedBox(height:5),Text(s,textAlign:TextAlign.center,style:const TextStyle(color:_deep,fontSize:9,fontWeight:FontWeight.bold))])));
  Widget _nav(String s,IconData i,VoidCallback f)=>Container(margin:const EdgeInsets.only(top:7),decoration:_box(),child:ListTile(dense:true,leading:Icon(i,color:_teal),title:Text(s,style:const TextStyle(color:_deep,fontSize:12)),trailing:const Icon(Icons.chevron_right,color:_muted),onTap:f));
  Widget _section(String title,List<String> values)=>_card(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(title,style:const TextStyle(color:_deep,fontWeight:FontWeight.bold,fontSize:13)),const SizedBox(height:8),...values.map(_row)]));
  Widget _row(String s){final p=s.split('|');return Padding(padding:const EdgeInsets.only(bottom:7),child:Row(children:[Expanded(child:Text(p.first,style:const TextStyle(color:_muted,fontSize:10))),Flexible(child:Text(p.length>1?p.sublist(1).join('|'):'',textAlign:TextAlign.right,style:const TextStyle(color:_deep,fontWeight:FontWeight.w600,fontSize:10)))]));}
  Widget _card(Widget child)=>Container(margin:const EdgeInsets.only(top:8,bottom:3),padding:const EdgeInsets.all(12),decoration:_box(),child:child);
  BoxDecoration _box()=>BoxDecoration(gradient:const LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[Colors.white,Color(0xFFF7FCFD)]),borderRadius:BorderRadius.circular(17),border:Border.all(color:const Color(0xFFD0E8EE),width:1),boxShadow:const[BoxShadow(color:Color(0x1B18536A),blurRadius:13,offset:Offset(0,6)),BoxShadow(color:Colors.white,blurRadius:2,offset:Offset(-2,-2))]);
  InputDecoration _input(String h,IconData i)=>InputDecoration(hintText:h,hintStyle:const TextStyle(color:_muted,fontSize:11),prefixIcon:Icon(i,color:_teal,size:19),filled:true,fillColor:Colors.white,contentPadding:const EdgeInsets.symmetric(horizontal:12,vertical:12),border:OutlineInputBorder(borderRadius:BorderRadius.circular(12),borderSide:const BorderSide(color:_line)),enabledBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(12),borderSide:const BorderSide(color:_line)));
}