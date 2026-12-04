part of 'dashboard_screen.dart';

class FinancialGoalsSection extends StatefulWidget {
  const FinancialGoalsSection({super.key, required this.database});
  final AppDatabase database;
  @override
  State<FinancialGoalsSection> createState()=>_FinancialGoalsSectionState();
}

class _FinancialGoalsSectionState extends State<FinancialGoalsSection> {
  Future<void> _edit({FinancialGoal? goal}) async {
    final title=TextEditingController(text:goal?.title??'');
    final target=TextEditingController(text:goal==null?'':formatThousands(goal.targetAmount));
    var date=goal?.targetDate??DateTime(DateTime.now().year,DateTime.now().month+6,DateTime.now().day);
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,setStateDialog)=>AlertDialog(
      title:Text(goal==null?'Buat target tabungan':'Edit target tabungan'),
      content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        TextField(controller:title,decoration:const InputDecoration(prefixIcon: Icon(Icons.flag_outlined), labelText:'Nama target')), const SizedBox(height: 12),
        TextField(controller:target,keyboardType:TextInputType.number, inputFormatters: const [RupiahInputFormatter()],decoration:const InputDecoration(prefixIcon: Icon(Icons.payments_outlined), labelText:'Nominal target (Rp)')),
        if(goal!=null) Padding(padding:const EdgeInsets.only(top:8),child:Text('Dana terkumpul dikelola melalui menu Setor, bukan diubah manual.',style:Theme.of(ctx).textTheme.bodySmall)),
        ListTile(contentPadding:EdgeInsets.zero,title:const Text('Target tanggal'),subtitle:Text(DateFormat('dd MMM yyyy','id_ID').format(date)),trailing:const Icon(Icons.calendar_month),onTap:()async{final d=await showDatePicker(context:ctx,initialDate:date,firstDate:DateTime(2020),lastDate:DateTime(2100));if(d!=null)setStateDialog(()=>date=d);}),
      ])),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Batal')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Simpan'))],
    )));
    if(ok==true){
      try{
        await widget.database.saveFinancialGoal(
          goalId:goal?.id,title:title.text,
          targetAmount:int.tryParse(target.text.replaceAll('.','').replaceAll(',',''))??0,
          savedAmount:goal?.savedAmount??0,targetDate:date,
        );
      }catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}
    }
    title.dispose();target.dispose();
  }

  Future<void> _contribute(FinancialGoal goal) async {
    final accounts=await widget.database.watchAccounts().first;
    if(!mounted)return;
    if(accounts.length<2){
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Tambahkan minimal dua rekening untuk mencatat setoran sebagai transfer.')));
      return;
    }
    final amount=TextEditingController();
    final note=TextEditingController();
    var fromId=accounts.first.id;
    var toId=accounts[1].id;
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,setDialog)=>AlertDialog(
      title:Text('Setor ke ${goal.title}'),
      content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        Text('Sisa target: ${_rupiah.format(goal.targetAmount-goal.savedAmount)}'),
        TextField(controller:amount,keyboardType:TextInputType.number, inputFormatters: const [RupiahInputFormatter()],decoration:const InputDecoration(prefixIcon: Icon(Icons.payments_outlined), labelText:'Nominal setoran (Rp)')), const SizedBox(height: 12),
        DropdownButtonFormField<String>(isExpanded: true, initialValue:fromId,decoration:const InputDecoration(prefixIcon: Icon(Icons.account_balance_wallet_outlined), labelText:'Rekening asal'),items:accounts.map((a)=>DropdownMenuItem(value:a.id,child:Text(a.name))).toList(),onChanged:(v){if(v!=null)setDialog(()=>fromId=v);}), const SizedBox(height: 12),
        DropdownButtonFormField<String>(isExpanded: true, initialValue:toId,decoration:const InputDecoration(prefixIcon: Icon(Icons.account_balance_wallet_outlined), labelText:'Rekening tujuan / tabungan'),items:accounts.map((a)=>DropdownMenuItem(value:a.id,child:Text(a.name))).toList(),onChanged:(v){if(v!=null)setDialog(()=>toId=v);}), const SizedBox(height: 12),
        TextField(controller:note,decoration:const InputDecoration(prefixIcon: Icon(Icons.notes_rounded), labelText:'Catatan (opsional)')),
        const SizedBox(height:6),
        Text('Saldo rekening asal berkurang dan rekening tujuan bertambah. Transfer tidak dihitung sebagai pengeluaran.',style:Theme.of(ctx).textTheme.bodySmall),
      ])),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Batal')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Simpan setoran'))],
    )));
    if(ok==true){
      try{
        await widget.database.addGoalContribution(
          goalId:goal.id,fromAccountId:fromId,toAccountId:toId,
          amount:int.tryParse(amount.text.replaceAll('.','').replaceAll(',',''))??0,
          note:note.text,
        );
        if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Setoran berhasil dicatat.')));
      }catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}
    }
    amount.dispose();note.dispose();
  }

  Future<void> _delete(FinancialGoal goal)async{
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Hapus target?'),content:Text('Target "${goal.title}" akan dihapus. Riwayat transfer yang sudah terjadi tetap tersimpan.'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Batal')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Hapus'))]));
    if(ok==true)await widget.database.deleteFinancialGoal(goal.id);
  }

  @override
  Widget build(BuildContext context)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Row(children:[Expanded(child:Text('Target tabungan',style:Theme.of(context).textTheme.titleMedium)),TextButton.icon(onPressed:_edit,icon:const Icon(Icons.add),label:const Text('Tambah'))]),
    StreamBuilder<List<FinancialGoal>>(stream:widget.database.watchFinancialGoals(),builder:(context,snapshot){
      final goals=snapshot.data??<FinancialGoal>[];
      if(goals.isEmpty)return const Card(child:Padding(padding:EdgeInsets.all(14),child:Text('Belum ada target tabungan.')));
      return Column(children:goals.map((goal){
        final remaining=goal.targetAmount-goal.savedAmount;
        final months=(goal.targetDate.year-DateTime.now().year)*12+goal.targetDate.month-DateTime.now().month;
        final monthly=remaining<=0?0:(months<=0?remaining:(remaining/months).ceil());
        final progress=(goal.savedAmount/goal.targetAmount).clamp(0.0,1.0);
        final goalColor = progress >= 1
            ? const Color(0xFF15966F)
            : Theme.of(context).colorScheme.primary;
        return Card(
          clipBehavior: Clip.antiAlias,
          child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children:[
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: goalColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.savings_outlined, color: goalColor),
            ),
            const SizedBox(width: 10),
            Expanded(child:Text(goal.title,style:const TextStyle(fontWeight:FontWeight.w700))),
            PopupMenuButton<String>(onSelected:(v){if(v=='edit')_edit(goal:goal);if(v=='delete')_delete(goal);},itemBuilder:(_)=>const [PopupMenuItem(value:'edit',child:Text('Edit')),PopupMenuItem(value:'delete',child:Text('Hapus'))]),
          ]),
          Text('${_rupiah.format(goal.savedAmount)} dari ${_rupiah.format(goal.targetAmount)}'),
          const SizedBox(height:8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 9,
              color: goalColor,
              backgroundColor: goalColor.withValues(alpha: 0.14),
            ),
          ),
          _OverviewLine(label:'Sisa target',value:_rupiah.format(remaining)),
          _OverviewLine(label:'Perlu ditabung per bulan',value:_rupiah.format(monthly)),
          Text('Target ${DateFormat('dd MMM yyyy','id_ID').format(goal.targetDate)} • ${(progress*100).round()}%',style:Theme.of(context).textTheme.bodySmall),
          const SizedBox(height:8),
          if(remaining>0) Align(alignment:Alignment.centerRight,child:FilledButton.tonalIcon(onPressed:()=>_contribute(goal),icon:const Icon(Icons.savings_outlined),label:const Text('Setor'))),
          StreamBuilder<List<FinanceTransaction>>(stream:widget.database.watchGoalContributions(goal.id),builder:(context,history){
            final items=history.data??<FinanceTransaction>[];
            if(items.isEmpty)return const SizedBox.shrink();
            return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              const Divider(),Text('Riwayat setoran',style:Theme.of(context).textTheme.labelLarge),
              ...items.take(3).map((item)=>ListTile(
                dense:true,contentPadding:EdgeInsets.zero,
                leading:const Icon(Icons.swap_horiz),
                title:Text(_rupiah.format(item.amount)),
                subtitle:Text('${DateFormat('dd MMM yyyy','id_ID').format(item.occurredAt)} • ${item.title}'),
              )),
            ]);
          }),
        ]),
            ),
        );
      }).toList());
    }),
  ]);
}
