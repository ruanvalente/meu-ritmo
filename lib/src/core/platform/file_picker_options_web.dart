import 'package:file_picker/file_picker.dart';
// A opção de não pré-carregar só existe no pacote web do
// file_picker aprovado (issue #70); ela não é exportada pela API
// principal. Sem ela, o padrão (withData: true) lê o arquivo
// inteiro para a memória ao escolher, antes de qualquer
// conferência de tamanho — arquivo gigante derrubaria a aba em
// vez de receber a mensagem calma de limite. Nenhuma dependência
// nova: file_picker_web já vem com o file_picker e a versão é a
// do lock. Se a API principal expuser a opção, este arquivo some.
// ignore: depend_on_referenced_packages
import 'package:file_picker_web/file_picker_web.dart';

WebOptions filePickerNoPreloadOptions() =>
    // withData está depreciado porque a leitura sob demanda vira o
    // único comportamento no file_picker 14; até lá, desligar a
    // pré-carga é o que garante tamanho conferido antes dos bytes.
    // ignore: deprecated_member_use
    const FilePickerWebOptions(withData: false);
